#include "frame_output.h"

#include <mfapi.h>
#include <mferror.h>

#include <atomic>
#include <cmath>
#include <cstdlib>
#include <utility>

#include "nv12.h"

using Microsoft::WRL::ComPtr;

namespace zx_camera {

namespace {

/// The most frames that the tasks of an app hold: the reader stops without a
/// few of its own.
constexpr int32_t kMaxFrames = 4;

constexpr DWORD kStream =
    static_cast<DWORD>(MF_SOURCE_READER_FIRST_VIDEO_STREAM);

/// How long to wait for the reader to let go of a frame it is reading.
constexpr DWORD kFlushTimeoutMs = 1000;

/// The clock of the core, zxc_now: QueryPerformanceCounter in nanoseconds.
int64_t Now() {
  LARGE_INTEGER frequency, count;
  QueryPerformanceFrequency(&frequency);
  QueryPerformanceCounter(&count);
  return count.QuadPart / frequency.QuadPart * 1000000000 +
         count.QuadPart % frequency.QuadPart * 1000000000 / frequency.QuadPart;
}

/// When the camera took it, on the clock of the core; 0 for now if the camera
/// tells on a clock of its own, or a time still to come, as a camera made by a
/// program may. The time of the sample, which Media Foundation gives a camera
/// on the system clock: the device timestamp is not on every frame, as a
/// camera that hands its frames over a few at once has it on the first of
/// them only.
int64_t TimeOf(IMFSample* sample) {
  LONGLONG sample_time = 0;
  if (FAILED(sample->GetSampleTime(&sample_time))) return 0;
  const int64_t time = static_cast<int64_t>(sample_time) * 100;
  const int64_t age = Now() - time;
  return age >= 0 && age < 2000000000 ? time : 0;
}

/// A buffer of the reader, locked for reading, with the sample it is of: the
/// reader uses neither again until both are let go of.
class LockedBuffer {
 public:
  LockedBuffer(IMFSample* sample, IMFMediaBuffer* buffer)
      : sample_(sample), buffer_(buffer) {}
  ~LockedBuffer() {
    if (!locked_) return;
    if (buffer_2d_) {
      buffer_2d_->Unlock2D();
    } else {
      buffer_->Unlock();
    }
  }

  LockedBuffer(const LockedBuffer&) = delete;
  LockedBuffer& operator=(const LockedBuffer&) = delete;

  /// `rows` of the stride `default_stride` are in the buffer, if it does not
  /// tell itself.
  bool Lock(int64_t default_stride, int32_t rows) {
    BYTE* top = nullptr;
    LONG pitch = 0;
    ComPtr<IMF2DBuffer2> buffer_2d_2;
    if (SUCCEEDED(buffer_.As(&buffer_2d_2))) {
      BYTE* start = nullptr;
      DWORD length = 0;
      if (SUCCEEDED(buffer_2d_2->Lock2DSize(MF2DBuffer_LockFlags_Read, &top,
                                            &pitch, &start, &length))) {
        buffer_2d_ = buffer_2d_2;
        Locked(top, pitch, start, length);
        return true;
      }
    }
    if (SUCCEEDED(buffer_.As(&buffer_2d_)) &&
        SUCCEEDED(buffer_2d_->Lock2D(&top, &pitch))) {
      // Rows of luma and of chroma, from the lowest in memory.
      const size_t length =
          static_cast<size_t>(std::labs(pitch)) * rows * 3 / 2;
      const BYTE* start = pitch >= 0 ? top : top + (rows * 3 / 2 - 1) * pitch;
      Locked(top, pitch, start, length);
      return true;
    }
    buffer_2d_.Reset();
    BYTE* data = nullptr;
    DWORD length = 0;
    if (FAILED(buffer_->Lock(&data, nullptr, &length))) return false;
    pitch = static_cast<LONG>(default_stride);
    // Bottom up, as with Lock2D: the chroma rows are below the luma ones.
    top = pitch >= 0 ? data
                     : data + (static_cast<int64_t>(rows) * 3 / 2 - 1) *
                                  static_cast<int64_t>(-pitch);
    Locked(top, pitch, data, length);
    return true;
  }

  const uint8_t* top() const { return top_; }
  int64_t pitch() const { return pitch_; }
  const uint8_t* start() const { return start_; }
  size_t length() const { return length_; }

  /// For the core.
  static void Release(void* buffer) {
    delete static_cast<LockedBuffer*>(buffer);
  }

 private:
  void Locked(const BYTE* top, LONG pitch, const BYTE* start, size_t length) {
    locked_ = true;
    top_ = top;
    pitch_ = pitch;
    start_ = start;
    length_ = length;
  }

  ComPtr<IMFSample> sample_;
  ComPtr<IMFMediaBuffer> buffer_;
  ComPtr<IMF2DBuffer> buffer_2d_;
  bool locked_ = false;
  const uint8_t* top_ = nullptr;
  int64_t pitch_ = 0;
  const uint8_t* start_ = nullptr;
  size_t length_ = 0;
};

ComPtr<IMFMediaType> FindNative(IMFSourceReader* reader, const Format& wanted) {
  for (DWORD i = 0;; i++) {
    ComPtr<IMFMediaType> type;
    if (FAILED(reader->GetNativeMediaType(kStream, i, &type))) return nullptr;
    Format format;
    if (devices::DescribeFormat(type.Get(), &format) &&
        format.subtype == wanted.subtype && format.width == wanted.width &&
        format.height == wanted.height &&
        format.rate_numerator == wanted.rate_numerator &&
        format.rate_denominator == wanted.rate_denominator) {
      return type;
    }
  }
}

}  // namespace

/// Takes what the reader tells to the output, until it is detached.
class ReaderCallback : public IMFSourceReaderCallback {
 public:
  explicit ReaderCallback(FrameOutput* output)
      : output_(output),
        flushed_(CreateEventW(nullptr, TRUE, FALSE, nullptr)) {}

  ReaderCallback(const ReaderCallback&) = delete;
  ReaderCallback& operator=(const ReaderCallback&) = delete;

  STDMETHODIMP QueryInterface(REFIID id, void** object) override {
    if (object == nullptr) return E_POINTER;
    if (id == __uuidof(IUnknown) || id == __uuidof(IMFSourceReaderCallback)) {
      *object = static_cast<IMFSourceReaderCallback*>(this);
      AddRef();
      return S_OK;
    }
    *object = nullptr;
    return E_NOINTERFACE;
  }

  STDMETHODIMP_(ULONG) AddRef() override { return ++references_; }

  STDMETHODIMP_(ULONG) Release() override {
    const ULONG left = --references_;
    if (left == 0) delete this;
    return left;
  }

  STDMETHODIMP OnReadSample(HRESULT result, DWORD, DWORD flags, LONGLONG,
                            IMFSample* sample) override {
    std::lock_guard<std::mutex> guard(lock_);
    if (output_ != nullptr) output_->OnSample(result, flags, sample);
    return S_OK;
  }

  STDMETHODIMP OnFlush(DWORD) override {
    SetEvent(flushed_);
    return S_OK;
  }

  STDMETHODIMP OnEvent(DWORD, IMFMediaEvent* event) override {
    std::lock_guard<std::mutex> guard(lock_);
    if (output_ != nullptr) output_->OnEvent(event);
    return S_OK;
  }

  /// Waits for what the reader is telling now.
  void Detach() {
    std::lock_guard<std::mutex> guard(lock_);
    output_ = nullptr;
  }

  HANDLE flushed() const { return flushed_; }

 private:
  ~ReaderCallback() { CloseHandle(flushed_); }

  std::atomic<ULONG> references_{1};
  std::mutex lock_;
  FrameOutput* output_;
  const HANDLE flushed_;
};

FrameOutput::FrameOutput(const Core* core, zxc_session* session,
                         std::shared_ptr<PreviewTexture> texture, bool mirrored,
                         Listener listener)
    : core_(core),
      session_(session),
      texture_(std::move(texture)),
      mirrored_(mirrored),
      listener_(std::move(listener)) {}

FrameOutput::~FrameOutput() { Stop(); }

HRESULT FrameOutput::Start(const Device& device, const Format& format,
                           double rate, std::function<void()> on_first,
                           std::function<void(HRESULT result)> on_error,
                           std::string* doing) {
  Stop();
  if (ended_) return E_UNEXPECTED;
  ComPtr<IMFAttributes> attributes;
  *doing = device.name + " cannot be opened";
  HRESULT result = MFCreateAttributes(&attributes, 2);
  if (SUCCEEDED(result)) {
    result =
        attributes->SetGUID(MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE,
                            MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE_VIDCAP_GUID);
  }
  if (SUCCEEDED(result)) {
    result = attributes->SetString(
        MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE_VIDCAP_SYMBOLIC_LINK,
        device.link.c_str());
  }
  if (SUCCEEDED(result))
    result = MFCreateDeviceSource(attributes.Get(), &source_);

  ComPtr<IMFSourceReader> reader;
  if (SUCCEEDED(result)) {
    *doing = "The frames of " + device.name + " cannot be read";
    callback_.Attach(new ReaderCallback(this));
    result = MFCreateAttributes(&attributes, 3);
  }
  if (SUCCEEDED(result)) {
    attributes->SetUnknown(MF_SOURCE_READER_ASYNC_CALLBACK, callback_.Get());
    // Decoders and converters to NV12 where the camera gives other frames.
    attributes->SetUINT32(MF_SOURCE_READER_ENABLE_ADVANCED_VIDEO_PROCESSING,
                          TRUE);
    attributes->SetUINT32(MF_LOW_LATENCY, TRUE);
    result = MFCreateSourceReaderFromMediaSource(source_.Get(),
                                                 attributes.Get(), &reader);
  }
  if (SUCCEEDED(result)) {
    reader->SetStreamSelection(static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS),
                               FALSE);
    result = reader->SetStreamSelection(kStream, TRUE);
  }

  ComPtr<IMFMediaType> input;
  if (SUCCEEDED(result)) {
    *doing = device.name + " refuses the format";
    const ComPtr<IMFMediaType> native = FindNative(reader.Get(), format);
    result = native ? MFCreateMediaType(&input) : MF_E_INVALIDMEDIATYPE;
    if (SUCCEEDED(result)) result = native->CopyAllItems(input.Get());
  }
  if (SUCCEEDED(result) && format.max_rate > format.min_rate + 0.01) {
    // Of a range of rates, the one chosen.
    result = MFSetAttributeRatio(input.Get(), MF_MT_FRAME_RATE,
                                 static_cast<UINT32>(std::llround(rate * 1000)),
                                 1000);
  }
  if (SUCCEEDED(result)) {
    result = reader->SetCurrentMediaType(kStream, nullptr, input.Get());
  }

  ComPtr<IMFMediaType> output;
  if (SUCCEEDED(result)) {
    *doing = "The frames of " + device.name + " cannot be turned into NV12";
    result = MFCreateMediaType(&output);
  }
  if (SUCCEEDED(result))
    result = output->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
  if (SUCCEEDED(result))
    result = output->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_NV12);
  if (SUCCEEDED(result)) {
    result = MFSetAttributeSize(output.Get(), MF_MT_FRAME_SIZE, format.width,
                                format.height);
  }
  if (SUCCEEDED(result)) {
    result = reader->SetCurrentMediaType(kStream, nullptr, output.Get());
  }
  Layout layout;
  if (SUCCEEDED(result)) result = ReadLayout(reader.Get(), &layout);
  if (FAILED(result)) {
    TearDown();
    return result;
  }

  {
    std::lock_guard<std::mutex> guard(lock_);
    reader_ = reader;
    layout_ = layout;
    on_ = true;
    disposed_ = false;
    on_first_ = std::move(on_first);
    on_error_ = std::move(on_error);
  }
  core_->Start(session_, kMaxFrames);
  core_started_ = true;
  {
    std::lock_guard<std::mutex> guard(lock_);
    result =
        reader_->ReadSample(kStream, 0, nullptr, nullptr, nullptr, nullptr);
  }
  if (FAILED(result)) {
    *doing = "The frames of " + device.name + " cannot be read";
    Stop();
  }
  return result;
}

void FrameOutput::Stop() {
  ComPtr<IMFSourceReader> reader;
  {
    std::lock_guard<std::mutex> guard(lock_);
    on_ = false;
    on_first_ = nullptr;
    on_error_ = nullptr;
    reader = reader_;
  }
  if (reader && callback_) {
    // The frame being read is dropped.
    ResetEvent(callback_->flushed());
    if (SUCCEEDED(
            reader->Flush(static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS)))) {
      WaitForSingleObject(callback_->flushed(), kFlushTimeoutMs);
    }
  }
  TearDown();
  if (core_started_) {
    core_started_ = false;
    core_->Stop(session_);
  }
}

void FrameOutput::TearDown() {
  // Nothing of the reader comes after this.
  if (callback_) callback_->Detach();
  {
    std::lock_guard<std::mutex> guard(lock_);
    reader_.Reset();
  }
  // Lets go of the camera, for other apps too.
  if (source_) source_->Shutdown();
  source_.Reset();
  callback_.Reset();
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

HRESULT FrameOutput::ReadLayout(IMFSourceReader* reader, Layout* layout) {
  ComPtr<IMFMediaType> type;
  HRESULT result = reader->GetCurrentMediaType(kStream, &type);
  UINT32 width = 0, height = 0;
  if (SUCCEEDED(result)) {
    result = MFGetAttributeSize(type.Get(), MF_MT_FRAME_SIZE, &width, &height);
  }
  if (SUCCEEDED(result) && (width == 0 || height == 0)) {
    result = MF_E_INVALIDMEDIATYPE;
  }
  if (FAILED(result)) return result;
  layout->width = static_cast<int32_t>(width);
  layout->height = static_cast<int32_t>(height);
  layout->buffer_height = static_cast<int32_t>(height);
  layout->x = layout->y = 0;
  // The part that is the picture, where the rest is padding.
  MFVideoArea area = {};
  if (SUCCEEDED(type->GetBlob(MF_MT_MINIMUM_DISPLAY_APERTURE,
                              reinterpret_cast<UINT8*>(&area), sizeof area,
                              nullptr))) {
    const int32_t x = area.OffsetX.value, y = area.OffsetY.value;
    const int32_t w = area.Area.cx, h = area.Area.cy;
    if (x >= 0 && y >= 0 && w > 0 && h > 0 && x + w <= layout->width &&
        y + h <= layout->height) {
      layout->x = x & ~1;
      layout->y = y & ~1;
      layout->width = w;
      layout->height = h;
    }
  }
  UINT32 stride = 0;
  if (SUCCEEDED(type->GetUINT32(MF_MT_DEFAULT_STRIDE, &stride))) {
    layout->stride = static_cast<INT32>(stride);
  } else {
    LONG computed = 0;
    MFGetStrideForBitmapInfoHeader(MFVideoFormat_NV12.Data1, width, &computed);
    layout->stride = computed;
  }
  switch (MFGetAttributeUINT32(type.Get(), MF_MT_YUV_MATRIX,
                               MFVideoTransferMatrix_BT601)) {
    case MFVideoTransferMatrix_BT709:
      layout->matrix = ZXC_MATRIX_BT709;
      break;
    case MFVideoTransferMatrix_BT2020_10:
    case MFVideoTransferMatrix_BT2020_12:
      layout->matrix = ZXC_MATRIX_BT2020;
      break;
    default:
      layout->matrix = ZXC_MATRIX_BT601;
  }
  layout->full_range =
      MFGetAttributeUINT32(type.Get(), MF_MT_VIDEO_NOMINAL_RANGE,
                           MFNominalRange_16_235) == MFNominalRange_0_255;
  return S_OK;
}

void FrameOutput::OnSample(HRESULT result, DWORD flags, IMFSample* sample) {
  if (FAILED(result)) {
    Fail(result);
    return;
  }
  if ((flags & MF_SOURCE_READERF_ERROR) != 0) {
    Fail(E_FAIL);
    return;
  }
  if ((flags & MF_SOURCE_READERF_ENDOFSTREAM) != 0) {
    Fail(MF_E_END_OF_STREAM);
    return;
  }
  Layout layout;
  ComPtr<IMFSourceReader> reader;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (!on_) return;
    layout = layout_;
    reader = reader_;
  }
  if ((flags & MF_SOURCE_READERF_CURRENTMEDIATYPECHANGED) != 0) {
    Layout changed;
    if (SUCCEEDED(ReadLayout(reader.Get(), &changed))) {
      const bool resized =
          changed.width != layout.width || changed.height != layout.height;
      layout = changed;
      {
        std::lock_guard<std::mutex> guard(lock_);
        layout_ = changed;
      }
      if (resized) listener_.on_size(layout.width, layout.height);
    }
  }
  if (sample != nullptr) Deliver(sample, layout);
  std::function<void()> first;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (!on_) return;
    if (sample != nullptr) first = std::exchange(on_first_, nullptr);
    // Under the lock: Stop either flushes this or finds no reader.
    result =
        reader_->ReadSample(kStream, 0, nullptr, nullptr, nullptr, nullptr);
  }
  if (first) first();
  if (FAILED(result)) Fail(result);
}

void FrameOutput::OnEvent(IMFMediaEvent* event) {
  MediaEventType type = MEUnknown;
  if (FAILED(event->GetType(&type))) return;
  if (type == MEVideoCaptureDeviceRemoved) {
    Fail(MF_E_VIDEO_RECORDING_DEVICE_INVALIDATED);
  } else if (type == MEVideoCaptureDevicePreempted) {
    Fail(MF_E_VIDEO_RECORDING_DEVICE_PREEMPTED);
  } else if (type == MEError) {
    HRESULT status = E_FAIL;
    event->GetStatus(&status);
    Fail(FAILED(status) ? status : E_FAIL);
  }
}

void FrameOutput::Fail(HRESULT result) {
  std::function<void(HRESULT result)> on_error;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (!on_) return;
    on_ = false;
    on_error = std::exchange(on_error_, nullptr);
  }
  if (on_error) on_error(result);
}

void FrameOutput::Deliver(IMFSample* sample, const Layout& layout) {
  ComPtr<IMFMediaBuffer> buffer;
  DWORD count = 0;
  sample->GetBufferCount(&count);
  if (FAILED(count == 1 ? sample->GetBufferByIndex(0, &buffer)
                        : sample->ConvertToContiguousBuffer(&buffer))) {
    return;
  }
  auto locked = std::make_unique<LockedBuffer>(sample, buffer.Get());
  Nv12 picture;
  const bool readable = locked->Lock(layout.stride, layout.buffer_height);
  if (readable) {
    picture = LocateNv12(locked->top(), locked->pitch(), layout.buffer_height,
                         layout.x, layout.y, layout.width, layout.height);
  }
  if (!readable || !LiesWithin(picture, locked->start(), locked->length())) {
    std::lock_guard<std::mutex> guard(lock_);
    if (!refusal_told_) {
      refusal_told_ = true;
      OutputDebugStringA(
          "zx_camera: the camera gives frames that cannot be read.\n");
    }
    return;
  }
  if (texture_) texture_->Show(picture, layout.matrix, layout.full_range);

  bool wanted;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (disposed_) return;
    wanted = wanted_;
  }
  bool gone;
  if (wanted) {
    zxc_frame frame = {};
    frame.time_ns = TimeOf(sample);
    frame.mirrored = mirrored_ ? 1 : 0;
    frame.color_matrix = layout.matrix;
    frame.full_range = layout.full_range ? 1 : 0;
    if (picture.stride > 0) {
      // The buffer itself, until the last task is done with it.
      DescribeFrame(picture, &frame);
      gone = !core_->Submit(session_, &frame, LockedBuffer::Release,
                            locked.release());
    } else {
      // Rows from the bottom up: the core wants them from the top down.
      uint8_t* block = nullptr;
      Nv12 upright;
      if (!CopyUpright(picture, &block, &upright)) return;
      locked.reset();
      DescribeFrame(upright, &frame);
      gone = !core_->Submit(session_, &frame, std::free, block);
    }
  } else {
    // Nothing for the core, which still tells whether it is gone.
    gone = core_->IsDisposed(session_);
  }
  if (gone) {
    {
      std::lock_guard<std::mutex> guard(lock_);
      disposed_ = true;
    }
    listener_.on_disposed();
  }
}

}  // namespace zx_camera
