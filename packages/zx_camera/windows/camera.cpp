#include "camera.h"

#include <utility>

#include "permission.h"

namespace zx_camera {

namespace {

/// How long to wait for the first frame. Cameras that have to be connected
/// take some seconds.
constexpr std::chrono::seconds kPatience(15);

/// How often to try again while another app has the camera: Windows does not
/// tell when it lets go.
constexpr std::chrono::seconds kRetry(2);

}  // namespace

std::shared_ptr<Camera> Camera::Open(int64_t number, const OpenMessage& message,
                                     std::shared_ptr<PreviewTexture> texture,
                                     std::shared_ptr<CameraEvents> events,
                                     TaskQueue* queue, CameraError* error) {
  if (permission::Check() != PermissionMessage::kGranted) {
    *error = CameraError{ErrorMessage::kPermissionDenied,
                         "The privacy settings of Windows do not let apps use "
                         "the camera."};
    return nullptr;
  }
  const Core* core = Core::Find();
  auto* session = reinterpret_cast<zxc_session*>(message.session());
  if (core == nullptr || session == nullptr) {
    *error = CameraError{ErrorMessage::kFailed, "There is no core."};
    return nullptr;
  }
  Device device;
  if (auto refused =
          devices::Choose(message.facing(), message.device(), &device)) {
    *error = *refused;
    return nullptr;
  }
  if (device.formats.empty()) {
    *error =
        FAILED(device.opening)
            ? CameraError::Of(device.opening, device.name + " cannot be opened")
            : CameraError{ErrorMessage::kUnsupported,
                          device.name + " has no frames that can be read."};
    return nullptr;
  }
  const std::optional<ModeChoice> choice =
      ChooseMode(devices::Candidates(device), static_cast<int>(message.width()),
                 static_cast<int>(message.height()), message.min_frame_rate(),
                 message.max_frame_rate());
  if (!choice) {
    *error = CameraError{ErrorMessage::kUnsupported,
                         device.name + " has no frames of this kind."};
    return nullptr;
  }
  bool mirrored = false;
  switch (message.mirror()) {
    case MirrorMessage::kFront:
      mirrored = device.facing == FacingMessage::kFront;
      break;
    case MirrorMessage::kAlways:
      mirrored = true;
      break;
    case MirrorMessage::kNever:
      break;
  }
  const Format format = device.formats[choice->index];
  std::shared_ptr<Camera> camera(
      new Camera(number, std::move(device), format, choice->max_rate, mirrored,
                 std::move(texture), std::move(events), queue));
  camera->Begin(core, session);
  return camera;
}

Camera::Camera(int64_t number, Device device, Format format, double rate,
               bool mirrored, std::shared_ptr<PreviewTexture> texture,
               std::shared_ptr<CameraEvents> events, TaskQueue* queue)
    : number_(number),
      device_(std::move(device)),
      format_(format),
      rate_(rate),
      mirrored_(mirrored),
      texture_(std::move(texture)),
      events_(std::move(events)),
      queue_(queue),
      width_(format.width),
      height_(format.height) {}

Camera::~Camera() {
  // Not closed: abandoned, or the plugin is going.
  frames_.reset();
}

void Camera::Begin(const Core* core, zxc_session* session) {
  std::weak_ptr<Camera> weak = weak_from_this();
  TaskQueue* queue = queue_;
  FrameOutput::Listener listener;
  listener.on_size = [weak, queue](int32_t width, int32_t height) {
    queue->Post([weak, width, height] {
      if (auto camera = weak.lock()) camera->OnSize(width, height);
    });
  };
  listener.on_disposed = [weak, queue] {
    queue->Post([weak] {
      auto camera = weak.lock();
      if (camera && !camera->is_closed_ && camera->on_disposed) {
        camera->on_disposed();
      }
    });
  };
  frames_ = std::make_unique<FrameOutput>(core, session, texture_, mirrored_,
                                          std::move(listener));
}

OpenedMessage Camera::Opened() const {
  return OpenedMessage(devices::Message(device_), View());
}

ViewMessage Camera::View() const {
  // Computers do not turn: frames are upright as they come.
  ViewMessage view(width_, height_, 0, mirrored_, 0, mirrored_);
  if (texture_) view.set_texture(texture_->id());
  return view;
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
        camera.FinishStart(CameraError{ErrorMessage::kFailed,
                                       "The camera delivers no frames."});
      },
      kPatience);
}

void Camera::TurnOn(int run) {
  std::weak_ptr<Camera> weak = weak_from_this();
  TaskQueue* queue = queue_;
  std::string doing;
  const HRESULT result = frames_->Start(
      device_, format_, rate_,
      [weak, queue, run] {
        queue->Post([weak, run] {
          if (auto camera = weak.lock()) camera->OnFrames(run);
        });
      },
      [weak, queue, run](HRESULT error) {
        queue->Post([weak, run, error] {
          if (auto camera = weak.lock()) camera->OnError(run, error);
        });
      },
      &doing);
  if (FAILED(result)) {
    if (IsInUse(result)) {
      OnError(run, result);
    } else {
      Fail(CameraError::Of(result, doing));
    }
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

void Camera::Abandon() {
  is_closed_ = true;
  frames_.reset();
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

void Camera::OnError(int run, HRESULT result) {
  if (is_closed_ || !is_on_ || run != run_) return;
  frames_->Stop();
  if (IsInUse(result)) {
    Interrupt(InterruptionMessage::kInUse);
    Later(
        [run](Camera& camera) {
          if (camera.is_on_ && camera.run_ == run && camera.interruption_) {
            camera.TurnOn(run);
          }
        },
        kRetry);
    return;
  }
  Fail(CameraError::Of(result, device_.name + " stopped giving frames"));
}

void Camera::OnSize(int32_t width, int32_t height) {
  if (is_closed_ || (width == width_ && height == height_)) return;
  width_ = width;
  height_ = height;
  events_->ViewChanged(number_, View());
}

void Camera::Interrupt(InterruptionMessage interruption) {
  if (interruption != interruption_) {
    interruption_ = interruption;
    events_->Interrupted(number_, interruption);
  }
  FinishStart(std::nullopt);
}

void Camera::DevicesChanged(const std::vector<Device>& devices) {
  if (is_closed_) return;
  for (const Device& device : devices) {
    if (devices::IsSame(device.link, device_.link)) return;
  }
  Fail(CameraError{ErrorMessage::kDisconnected,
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
