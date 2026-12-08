#ifndef ZX_CAMERA_CAMERA_EVENTS_H_
#define ZX_CAMERA_CAMERA_EVENTS_H_

#include <flutter_linux/flutter_linux.h>

#include <functional>
#include <memory>
#include <optional>

#include "camera_error.h"
#include "messages.g.h"
#include "threads.h"

namespace zx_camera {

/// Tells Dart what happens, in order. From any thread. Holds the messenger
/// weakly: the messenger holds the plugin, which goes with it.
class CameraEvents {
 public:
  CameraEvents(FlBinaryMessenger* messenger,
               std::shared_ptr<MainThread> main_thread);
  ~CameraEvents();

  CameraEvents(const CameraEvents&) = delete;
  CameraEvents& operator=(const CameraEvents&) = delete;

  /// Takes the list.
  void DevicesChanged(FlValue* devices);
  /// Takes the view.
  void ViewChanged(int64_t camera, ZxCameraViewMessage* view);
  void Interrupted(int64_t camera,
                   std::optional<ZxCameraInterruptionMessage> interruption);
  void Failed(int64_t camera, CameraError error);

 private:
  struct Messenger;

  /// Runs `call` on the platform thread with the API, while the messenger is.
  void Post(std::function<void(ZxCameraZxCameraFlutterApi* api)> call);

  const std::shared_ptr<MainThread> main_thread_;
  const std::shared_ptr<Messenger> messenger_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_EVENTS_H_
