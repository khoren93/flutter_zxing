#include "frame_output.h"

#include <fcntl.h>
#include <glib.h>
#include <poll.h>
#include <pthread.h>
#include <sys/eventfd.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#include <cerrno>
#include <cmath>
#include <cstdlib>
#include <ctime>
#include <utility>
#include <vector>

namespace zx_camera {

namespace {

/// The most frames that the tasks of an app hold.
constexpr int32_t kMaxFrames = 4;

/// Buffers of the driver: those the tasks may hold, and some for the driver to
/// fill meanwhile.
constexpr uint32_t kBuffers = kMaxFrames + 2;

/// How long to wait when every buffer is held: V4L2 tells it by an error.
constexpr int kHeldWaitMs = 5;

/// Frames in a row that cannot be read before the log tells.
constexpr int kUnreadableTold = 30;

int Ioctl(int fd, unsigned long request, void* arg) {
  int result;
  do {
    result = ioctl(fd, request, arg);
  } while (result == -1 && errno == EINTR);
  return result;
}

/// The clock of the core, zxc_now.
int64_t Now() {
  timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return static_cast<int64_t>(now.tv_sec) * 1000000000 + now.tv_nsec;
}

/// When the camera took it, on the clock of the core; 0 for now if the driver
/// tells on another clock, or a time still to come.
int64_t TimeOf(const v4l2_buffer& buffer) {
  if ((buffer.flags & V4L2_BUF_FLAG_TIMESTAMP_MASK) !=
      V4L2_BUF_FLAG_TIMESTAMP_MONOTONIC) {
    return 0;
  }
  const int64_t time =
      static_cast<int64_t>(buffer.timestamp.tv_sec) * 1000000000 +
      static_cast<int64_t>(buffer.timestamp.tv_usec) * 1000;
  const int64_t age = Now() - time;
  return age >= 0 && age < 2000000000 ? time : 0;
}

/// Bytes of a row of the first plane, where the driver does not tell.
int32_t DefaultStride(uint32_t pixel_format, int32_t width) {
  return pixel_format == V4L2_PIX_FMT_YUYV ? width * 2 : width;
}

bool IsJpeg(uint32_t pixel_format) {
  return pixel_format == V4L2_PIX_FMT_MJPEG ||
         pixel_format == V4L2_PIX_FMT_JPEG;
}

/// The connection that the bus_info of a node tells, as in Device::id.
bool IsSameConnection(const Device& device, const char* bus) {
  const std::string id = device.id.substr(0, device.id.find('#'));
  return id == bus;
}

}  // namespace

/// The buffers of a camera that is on, mapped for reading. A frame in one of
/// them that the core holds keeps them: the camera may be off by then.
class Stream {
 public:
  Stream() = default;
  ~Stream() {
    Close();
    for (const Mapping& mapping : mappings_) {
      munmap(mapping.data, mapping.length);
    }
    if (fd_ >= 0) close(fd_);
  }

  Stream(const Stream&) = delete;
  Stream& operator=(const Stream&) = delete;

  /// Of the queue, before anything else.
  int Open(const std::string& path) {
    fd_ = open(path.c_str(), O_RDWR | O_NONBLOCK | O_CLOEXEC);
    return fd_ < 0 ? errno : 0;
  }

  int fd() const { return fd_; }

  /// Asks for the buffers, maps them and gives them to the driver.
  int Map(uint32_t count) {
    v4l2_requestbuffers request = {};
    request.count = count;
    request.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
    request.memory = V4L2_MEMORY_MMAP;
    if (Ioctl(fd_, VIDIOC_REQBUFS, &request) != 0) return errno;
    if (request.count < 2) return ENOMEM;
    orphans_ =
        (request.capabilities & V4L2_BUF_CAP_SUPPORTS_ORPHANED_BUFS) != 0;
    for (uint32_t i = 0; i < request.count; i++) {
      v4l2_buffer buffer = {};
      buffer.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
      buffer.memory = V4L2_MEMORY_MMAP;
      buffer.index = i;
      if (Ioctl(fd_, VIDIOC_QUERYBUF, &buffer) != 0) return errno;
      void* data = mmap(nullptr, buffer.length, PROT_READ, MAP_SHARED, fd_,
                        buffer.m.offset);
      if (data == MAP_FAILED) return errno;
      mappings_.push_back(Mapping{static_cast<uint8_t*>(data), buffer.length});
      if (Ioctl(fd_, VIDIOC_QBUF, &buffer) != 0) return errno;
    }
    return 0;
  }

  int StreamOn() {
    int type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
    if (Ioctl(fd_, VIDIOC_STREAMON, &type) != 0) return errno;
    std::lock_guard<std::mutex> guard(lock_);
    streaming_ = true;
    return 0;
  }

  /// Stops it and lets go of the camera: at once where the driver lets
  /// buffers outlive their queue, otherwise when the core lets go of the last
  /// one it holds.
  void Close() {
    std::lock_guard<std::mutex> guard(lock_);
    if (fd_ < 0) return;
    if (streaming_) {
      streaming_ = false;
      int type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
      Ioctl(fd_, VIDIOC_STREAMOFF, &type);
    }
    if (orphans_) {
      v4l2_requestbuffers request = {};
      request.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
      request.memory = V4L2_MEMORY_MMAP;
      Ioctl(fd_, VIDIOC_REQBUFS, &request);
      close(fd_);
      fd_ = -1;
    }
  }

  const uint8_t* data(uint32_t index) const { return mappings_[index].data; }
  size_t length(uint32_t index) const { return mappings_[index].length; }
  size_t count() const { return mappings_.size(); }

  /// Gives a buffer back to the driver to fill, if it still streams. From any
  /// thread.
  void Requeue(uint32_t index) {
    std::lock_guard<std::mutex> guard(lock_);
    if (!streaming_) return;
    v4l2_buffer buffer = {};
    buffer.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
    buffer.memory = V4L2_MEMORY_MMAP;
    buffer.index = index;
    Ioctl(fd_, VIDIOC_QBUF, &buffer);
  }

 private:
  struct Mapping {
    uint8_t* data;
    size_t length;
  };

  int fd_ = -1;
  bool orphans_ = false;
  std::vector<Mapping> mappings_;
  std::mutex lock_;
  bool streaming_ = false;
};

namespace {

/// A buffer of the driver that the core holds.
struct Lent {
  std::shared_ptr<Stream> stream;
  uint32_t index;

  /// For the core.
  static void Release(void* buffer) {
    auto* lent = static_cast<Lent*>(buffer);
    lent->stream->Requeue(lent->index);
    delete lent;
  }
};

}  // namespace

FrameOutput::FrameOutput(const Core* core, zxc_session* session,
                         std::shared_ptr<PreviewTexture> texture, bool mirrored,
                         Listener listener)
    : core_(core),
      session_(session),
      texture_(std::move(texture)),
      mirrored_(mirrored),
      listener_(std::move(listener)) {}

FrameOutput::~FrameOutput() { Stop(); }

int FrameOutput::Start(const Device& device, const Format& format, double rate,
                       std::function<void()> on_first,
                       std::function<void(int error)> on_error,
                       std::string* doing, int32_t* width, int32_t* height) {
  Stop();
  if (ended_) return EINVAL;
  auto stream = std::make_shared<Stream>();
  *doing = device.name + " cannot be opened";
  if (const int error = stream->Open(device.path)) return error;
  const int fd = stream->fd();
  v4l2_capability capability = {};
  if (Ioctl(fd, VIDIOC_QUERYCAP, &capability) != 0) return errno;
  // Its node may be that of another camera by now.
  if (!IsSameConnection(device,
                        reinterpret_cast<const char*>(capability.bus_info))) {
    return ENODEV;
  }

  *doing = device.name + " refuses the format";
  v4l2_format chosen = {};
  chosen.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
  chosen.fmt.pix.pixelformat = format.pixel_format;
  chosen.fmt.pix.width = static_cast<uint32_t>(format.width);
  chosen.fmt.pix.height = static_cast<uint32_t>(format.height);
  chosen.fmt.pix.field = V4L2_FIELD_NONE;
  if (Ioctl(fd, VIDIOC_S_FMT, &chosen) != 0) return errno;
  const v4l2_pix_format& pix = chosen.fmt.pix;
  if (pix.pixelformat != format.pixel_format || pix.width == 0 ||
      pix.height == 0) {
    return EINVAL;
  }
  Layout layout;
  layout.pixel_format = pix.pixelformat;
  layout.width = static_cast<int32_t>(pix.width);
  layout.height = static_cast<int32_t>(pix.height);
  layout.stride = pix.bytesperline != 0
                      ? static_cast<int32_t>(pix.bytesperline)
                      : DefaultStride(pix.pixelformat, layout.width);
  layout.size = pix.sizeimage;
  ReadColors(pix.colorspace, pix.ycbcr_enc, pix.quantization, &layout);

  // Of the rates it has, the one chosen; a camera without them keeps its own.
  v4l2_streamparm parameters = {};
  parameters.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
  if (Ioctl(fd, VIDIOC_G_PARM, &parameters) == 0 &&
      (parameters.parm.capture.capability & V4L2_CAP_TIMEPERFRAME) != 0 &&
      rate > 0) {
    parameters.parm.capture.timeperframe.numerator = 1000;
    parameters.parm.capture.timeperframe.denominator =
        static_cast<uint32_t>(std::lround(rate * 1000));
    Ioctl(fd, VIDIOC_S_PARM, &parameters);
  }

  *doing = "The frames of " + device.name + " cannot be read";
  if (const int error = stream->Map(kBuffers)) return error;
  if (const int error = stream->StreamOn()) return error;
  const int stop = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
  if (stop < 0) return errno;

  {
    std::lock_guard<std::mutex> guard(lock_);
    on_ = true;
    disposed_ = false;
    on_first_ = std::move(on_first);
    on_error_ = std::move(on_error);
  }
  core_->Start(session_, kMaxFrames);
  core_started_ = true;
  unreadable_ = 0;
  stream_ = stream;
  stop_ = stop;
  thread_ =
      std::thread(&FrameOutput::Run, this, std::move(stream), stop, layout);
  *width = layout.width;
  *height = layout.height;
  return 0;
}

void FrameOutput::Stop() {
  {
    std::lock_guard<std::mutex> guard(lock_);
    on_ = false;
    on_first_ = nullptr;
    on_error_ = nullptr;
  }
  if (thread_.joinable()) {
    const uint64_t one = 1;
    (void)!write(stop_, &one, sizeof one);
    thread_.join();
  }
  if (stop_ >= 0) {
    close(stop_);
    stop_ = -1;
  }
  if (stream_) {
    stream_->Close();
    stream_.reset();
  }
  if (core_started_) {
    core_started_ = false;
    core_->Stop(session_);
  }
}

void FrameOutput::End() {
  Stop();
  if (!ended_) {
    ended_ = true;
    core_->End(session_);
  }
}

void FrameOutput::Want(bool wanted) {
  std::lock_guard<std::mutex> guard(lock_);
  wanted_ = wanted;
}

void FrameOutput::Run(std::shared_ptr<Stream> stream, int stop, Layout layout) {
  pthread_setname_np(pthread_self(), "zx_camera_frame");
  pollfd fds[2] = {{stream->fd(), POLLIN, 0}, {stop, POLLIN, 0}};
  while (true) {
    if (poll(fds, 2, -1) < 0) {
      if (errno == EINTR) continue;
      Fail(errno);
      return;
    }
    if (fds[1].revents != 0) return;
    v4l2_buffer buffer = {};
    buffer.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
    buffer.memory = V4L2_MEMORY_MMAP;
    if (Ioctl(stream->fd(), VIDIOC_DQBUF, &buffer) != 0) {
      if (errno != EAGAIN) {
        Fail(errno);
        return;
      }
      // Every buffer is held: the driver has none to fill.
      if ((fds[0].revents & POLLERR) != 0) poll(&fds[1], 1, kHeldWaitMs);
      continue;
    }
    if (buffer.index >= stream->count() ||
        (buffer.flags & V4L2_BUF_FLAG_ERROR) != 0) {
      // Broken on the way, as frames of USB may be.
      stream->Requeue(buffer.index);
      continue;
    }
    Deliver(stream, buffer, layout);
  }
}

void FrameOutput::Deliver(const std::shared_ptr<Stream>& stream,
                          const v4l2_buffer& buffer, const Layout& layout) {
  const uint32_t index = buffer.index;
  const uint8_t* data = stream->data(index);
  size_t used = buffer.bytesused;
  if (used == 0 || used > stream->length(index)) used = stream->length(index);
  bool for_core;
  {
    std::lock_guard<std::mutex> guard(lock_);
    for_core = wanted_ && !disposed_;
  }

  // Of a camera whose frames the core does not read as they are: a copy that
  // it does, which lets the buffer go back to the driver at once.
  zxc_frame frame = {};
  void* copy = nullptr;
  bool readable = true;
  if (texture_ || for_core) {
    if (layout.pixel_format == V4L2_PIX_FMT_YUYV) {
      copy = std::malloc(Nv12Size(layout.width, layout.height));
      readable =
          copy != nullptr &&
          YuyvToNv12(layout, data, used, static_cast<uint8_t*>(copy), &frame);
    } else if (IsJpeg(layout.pixel_format)) {
      copy = std::malloc(JpegSize(layout.width, layout.height));
      readable =
          copy != nullptr &&
          DecodeJpeg(layout, data, used, static_cast<uint8_t*>(copy), &frame);
    } else {
      readable = DescribeFrame(layout, data, used, &frame);
    }
  }
  const bool lend = copy == nullptr && for_core && readable;
  if (!lend) stream->Requeue(index);
  if (!readable) {
    std::free(copy);
    // Cameras of USB break a frame of JPEG now and then, the first ones most.
    if (++unreadable_ == kUnreadableTold) {
      g_warning("zx_camera: the camera gives frames that cannot be read.");
    }
    return;
  }
  unreadable_ = 0;
  frame.time_ns = TimeOf(buffer);
  frame.mirrored = mirrored_ ? 1 : 0;
  if (texture_) texture_->Show(frame);

  bool gone;
  if (for_core) {
    gone = copy != nullptr ? !core_->Submit(session_, &frame, std::free, copy)
                           : !core_->Submit(session_, &frame, Lent::Release,
                                            new Lent{stream, index});
  } else {
    std::free(copy);
    // Nothing for the core, which still tells whether it is gone.
    gone = core_->IsDisposed(session_);
  }
  std::function<void()> first;
  bool told_gone = false;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (on_) first = std::exchange(on_first_, nullptr);
    if (gone && !disposed_) {
      disposed_ = true;
      told_gone = true;
    }
  }
  if (first) first();
  if (told_gone) listener_.on_disposed();
}

void FrameOutput::Fail(int error) {
  std::function<void(int error)> on_error;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (!on_) return;
    on_ = false;
    on_error = std::exchange(on_error_, nullptr);
  }
  if (on_error) on_error(error);
}

}  // namespace zx_camera
