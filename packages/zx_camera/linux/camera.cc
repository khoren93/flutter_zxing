#include "camera.h"

#include <utility>

#include "frame_output.h"
#include "pipewire.h"

namespace zx_camera {

namespace {

/// How long to wait for the first frame. Cameras that have to be connected
/// take some seconds.
constexpr std::chrono::seconds kPatience(15);

/// How often to try again while another app has the camera: V4L2 does not
/// tell when it lets go.
constexpr std::chrono::seconds kRetry(2);

/// How long the node of a camera that was pulled out may stay: the frames stop
/// a little before it goes.
constexpr std::chrono::milliseconds kGoing(500);

bool Has(const std::vector<Device>& devices, const Device& device) {
  for (const Device& other : devices) {
    if (other.id == device.id) return true;
  }
  return false;
}

}  // namespace

std::shared_ptr<Camera> Camera::Open(int64_t number,
                                     ZxCameraOpenMessage* message,
                                     const Sources& sources,
                                     std::shared_ptr<PreviewTexture> texture,
                                     std::shared_ptr<CameraEvents> events,
                                     TaskQueue* queue, CameraError* error) {
  const Core* core = Core::Find();
  auto* session = reinterpret_cast<zxc_session*>(
      zx_camera_open_message_get_session(message));
  if (core == nullptr || session == nullptr) {
    *error = CameraError{ZX_CAMERA_ERROR_MESSAGE_FAILED, "There is no core."};
    return nullptr;
  }
  Device device;
  if (auto refused = devices::Choose(
          sources, zx_camera_open_message_get_facing(message),
          zx_camera_open_message_get_device(message), &device)) {
    *error = *refused;
    return nullptr;
  }
  if (device.id == kPortalCamera) {
    *error = CameraError{ZX_CAMERA_ERROR_MESSAGE_PERMISSION_DENIED,
                         "The user has not let the app have the camera."};
    return nullptr;
  }
  if (!device.node.empty() && !sources.pipewire) {
    *error = CameraError{ZX_CAMERA_ERROR_MESSAGE_DISCONNECTED,
                         device.name + " is not there any more."};
    return nullptr;
  }
  if (device.formats.empty()) {
    *error =
        device.opening != 0
            ? CameraError::Of(device.opening, device.name + " cannot be opened")
            : CameraError{ZX_CAMERA_ERROR_MESSAGE_UNSUPPORTED,
                          device.name + " has no frames that can be read."};
    return nullptr;
  }
  const std::optional<ModeChoice> choice =
      ChooseMode(devices::Candidates(device),
                 static_cast<int>(zx_camera_open_message_get_width(message)),
                 static_cast<int>(zx_camera_open_message_get_height(message)),
                 zx_camera_open_message_get_min_frame_rate(message),
                 zx_camera_open_message_get_max_frame_rate(message));
  if (!choice) {
    *error = CameraError{ZX_CAMERA_ERROR_MESSAGE_UNSUPPORTED,
                         device.name + " has no frames of this kind."};
    return nullptr;
  }
  bool mirrored = false;
  switch (zx_camera_open_message_get_mirror(message)) {
    case ZX_CAMERA_MIRROR_MESSAGE_FRONT:
      mirrored = device.facing == ZX_CAMERA_FACING_MESSAGE_FRONT;
      break;
    case ZX_CAMERA_MIRROR_MESSAGE_ALWAYS:
      mirrored = true;
      break;
    case ZX_CAMERA_MIRROR_MESSAGE_NEVER:
      break;
  }
  const Format format = device.formats[choice->index];
  std::shared_ptr<Camera> camera(
      new Camera(number, sources, std::move(device), format, choice->max_rate,
                 mirrored, std::move(texture), std::move(events), queue));
  camera->Begin(core, session);
  return camera;
}

Camera::Camera(int64_t number, Sources sources, Device device, Format format,
               double rate, bool mirrored,
               std::shared_ptr<PreviewTexture> texture,
               std::shared_ptr<CameraEvents> events, TaskQueue* queue)
    : number_(number),
      sources_(std::move(sources)),
      device_(std::move(device)),
      format_(std::move(format)),
      rate_(rate),
      mirrored_(mirrored),
      texture_(std::move(texture)),
      events_(std::move(events)),
      queue_(queue),
      width_(format_.width),
      height_(format_.height) {}

Camera::~Camera() {
  // Not closed: the plugin is going.
  frames_.reset();
}

void Camera::Begin(const Core* core, zxc_session* session) {
  std::weak_ptr<Camera> weak = weak_from_this();
  TaskQueue* queue = queue_;
  Output::Listener listener;
  listener.on_disposed = [weak, queue] {
    queue->Post([weak] {
      auto camera = weak.lock();
      if (camera && !camera->is_closed_ && camera->on_disposed) {
        camera->on_disposed();
      }
    });
  };
  if (device_.node.empty()) {
    frames_ = std::make_unique<FrameOutput>(core, session, texture_, mirrored_,
                                            std::move(listener));
  } else {
    frames_ = NewPipeWireOutput(sources_.pipewire, core, session, texture_,
                                mirrored_, std::move(listener));
  }
}

ZxCameraOpenedMessage* Camera::Opened() const {
  g_autoptr(ZxCameraDeviceMessage) device = devices::Message(device_);
  g_autoptr(ZxCameraViewMessage) view = View();
  return zx_camera_opened_message_new(device, view);
}

ZxCameraViewMessage* Camera::View() const {
  // Computers do not turn: frames are upright as they come.
  int64_t texture = texture_ ? texture_->id() : 0;
  return zx_camera_view_message_new(width_, height_, 0, mirrored_,
                                    texture_ ? &texture : nullptr, 0,
                                    mirrored_);
}

void Camera::Later(std::function<void(Camera&)> call,
                   std::chrono::milliseconds delay) {
  std::weak_ptr<Camera> weak = weak_from_this();
  queue_->PostAfter(delay, [weak, call = std::move(call)] {
    auto camera = weak.lock();
    if (camera && !camera->is_closed_) call(*camera);
  });
}

// On and off.

void Camera::Start(Completion completion) {
  run_++;
  const int run = run_;
  is_on_ = true;
  interruption_.reset();
  started_ = std::move(completion);
  TurnOn(run);
  Later(
      [run](Camera& camera) {
        if (camera.run_ != run || !camera.started_) return;
        camera.FinishStart(CameraError{ZX_CAMERA_ERROR_MESSAGE_FAILED,
                                       "The camera delivers no frames."});
      },
      kPatience);
}

void Camera::TurnOn(int run) {
  std::weak_ptr<Camera> weak = weak_from_this();
  TaskQueue* queue = queue_;
  std::string doing;
  int32_t width = width_, height = height_;
  const int error = frames_->Start(
      device_, format_, rate_,
      [weak, queue, run] {
        queue->Post([weak, run] {
          if (auto camera = weak.lock()) camera->OnFrames(run);
        });
      },
      [weak, queue, run](int error) {
        queue->Post([weak, run, error] {
          if (auto camera = weak.lock()) camera->OnError(run, error);
        });
      },
      &doing, &width, &height);
  if (error == 0) {
    OnSize(width, height);
  } else if (IsInUse(error)) {
    OnError(run, error);
  } else {
    Fail(CameraError::Of(error, doing));
  }
}

void Camera::FinishStart(std::optional<CameraError> error) {
  if (!started_) return;
  Completion started = std::exchange(started_, nullptr);
  if (error) TurnOff();
  started(std::move(error));
}

void Camera::Stop() {
  TurnOff();
  FinishStart(std::nullopt);
}

void Camera::SetFrames(bool wanted) { frames_->Want(wanted); }

void Camera::TurnOff() {
  is_on_ = false;
  interruption_.reset();
  run_++;
  frames_->Stop();
}

void Camera::Close() {
  if (is_closed_) return;
  is_closed_ = true;
  TurnOff();
  frames_->End();
  FinishStart(std::nullopt);
  if (texture_) texture_->Unregister();
}

// What happens to it.

void Camera::OnFrames(int run) {
  if (!is_on_ || run != run_) return;
  if (interruption_) {
    interruption_.reset();
    events_->Interrupted(number_, std::nullopt);
  }
  FinishStart(std::nullopt);
}

void Camera::OnError(int run, int error) {
  if (is_closed_ || !is_on_ || run != run_) return;
  frames_->Stop();
  if (IsInUse(error)) {
    Interrupt(ZX_CAMERA_INTERRUPTION_MESSAGE_IN_USE);
    Later(
        [run](Camera& camera) {
          if (camera.is_on_ && camera.run_ == run && camera.interruption_) {
            camera.TurnOn(run);
          }
        },
        kRetry);
    return;
  }
  // A camera that was pulled out says so by an error of its own first: the
  // cameras of the computer then tell.
  Later(
      [run, error](Camera& camera) {
        if (camera.run_ != run || camera.has_failed_) return;
        if (!Has(devices::All(camera.sources_), camera.device_)) {
          camera.Fail(CameraError{ZX_CAMERA_ERROR_MESSAGE_DISCONNECTED,
                                  camera.device_.name + " was disconnected."});
        } else {
          camera.Fail(CameraError::Of(
              error, camera.device_.name + " stopped giving frames"));
        }
      },
      kGoing);
}

void Camera::OnSize(int32_t width, int32_t height) {
  if (is_closed_ || (width == width_ && height == height_)) return;
  width_ = width;
  height_ = height;
  events_->ViewChanged(number_, View());
}

void Camera::Interrupt(ZxCameraInterruptionMessage interruption) {
  if (interruption != interruption_) {
    interruption_ = interruption;
    events_->Interrupted(number_, interruption);
  }
  FinishStart(std::nullopt);
}

void Camera::DevicesChanged(const std::vector<Device>& devices) {
  if (is_closed_ || Has(devices, device_)) return;
  Fail(CameraError{ZX_CAMERA_ERROR_MESSAGE_DISCONNECTED,
                   device_.name + " was disconnected."});
}

/// Nothing comes of it any more until Dart closes it.
void Camera::Fail(const CameraError& error) {
  if (started_) {
    FinishStart(error);
    return;
  }
  if (has_failed_) return;
  has_failed_ = true;
  TurnOff();
  events_->Failed(number_, error);
}

}  // namespace zx_camera
