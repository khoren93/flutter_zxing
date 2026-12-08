#ifndef ZX_CAMERA_CAMERA_H_
#define ZX_CAMERA_CAMERA_H_

#include <chrono>
#include <functional>
#include <memory>
#include <optional>
#include <vector>

#include "camera_error.h"
#include "camera_events.h"
#include "devices.h"
#include "messages.g.h"
#include "output.h"
#include "preview_texture.h"
#include "threads.h"

namespace zx_camera {

/// An open camera. Everything is called on the queue of the cameras.
class Camera : public std::enable_shared_from_this<Camera> {
 public:
  using Completion = std::function<void(std::optional<CameraError>)>;

  /// Chooses the device and its mode, without turning it on. The texture
  /// is registered. Null, and why in `error`, if it cannot be opened.
  static std::shared_ptr<Camera> Open(int64_t number,
                                      ZxCameraOpenMessage* message,
                                      const Sources& sources,
                                      std::shared_ptr<PreviewTexture> texture,
                                      std::shared_ptr<CameraEvents> events,
                                      TaskQueue* queue, CameraError* error);

  ~Camera();

  Camera(const Camera&) = delete;
  Camera& operator=(const Camera&) = delete;

  /// What it was opened as: a new reference.
  ZxCameraOpenedMessage* Opened() const;

  /// Calls `completion` when frames come, or when there is something in their
  /// way.
  void Start(Completion completion);
  void Stop();

  /// The preview needs the frames: they still come, and only the core gets
  /// none.
  void SetFrames(bool wanted);

  void Close();

  /// The cameras of the computer now: it fails if its own is gone.
  void DevicesChanged(const std::vector<Device>& devices);

  /// The core does not want its frames any more.
  std::function<void()> on_disposed;

 private:
  Camera(int64_t number, Sources sources, Device device, Format format,
         double rate, bool mirrored, std::shared_ptr<PreviewTexture> texture,
         std::shared_ptr<CameraEvents> events, TaskQueue* queue);

  /// Creates the output, which calls back through a weak pointer.
  void Begin(const Core* core, zxc_session* session);

  /// A new reference.
  ZxCameraViewMessage* View() const;
  void TurnOn(int run);
  void TurnOff();
  void FinishStart(std::optional<CameraError> error);

  void OnFrames(int run);
  void OnError(int run, int error);
  void OnSize(int32_t width, int32_t height);
  void Interrupt(ZxCameraInterruptionMessage interruption);
  void Fail(const CameraError& error);

  /// Runs `call` on the queue, if the camera is still there then.
  void Later(std::function<void(Camera&)> call,
             std::chrono::milliseconds delay = std::chrono::milliseconds(0));

  const int64_t number_;
  const Sources sources_;
  const Device device_;
  const Format format_;
  const double rate_;
  const bool mirrored_;
  const std::shared_ptr<PreviewTexture> texture_;
  const std::shared_ptr<CameraEvents> events_;
  TaskQueue* const queue_;
  std::unique_ptr<Output> frames_;

  int32_t width_;
  int32_t height_;
  bool is_on_ = false;
  bool is_closed_ = false;
  bool has_failed_ = false;
  std::optional<ZxCameraInterruptionMessage> interruption_;

  /// Counts the times it was turned on, to know what is of the one before.
  int run_ = 0;
  Completion started_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_H_
