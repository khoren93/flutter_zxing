#ifndef ZX_CAMERA_CAMERA_EVENTS_H_
#define ZX_CAMERA_CAMERA_EVENTS_H_

#include <flutter/binary_messenger.h>

#include <memory>
#include <optional>

#include "camera_error.h"
#include "messages.g.h"
#include "threads.h"

namespace zx_camera {

/// Tells Dart what happens, in order. From any thread.
class CameraEvents {
 public:
  CameraEvents(flutter::BinaryMessenger* messenger,
               std::shared_ptr<MainThread> main_thread);

  void DevicesChanged(flutter::EncodableList devices);
  void ViewChanged(int64_t camera, ViewMessage view);
  void Interrupted(int64_t camera,
                   std::optional<InterruptionMessage> interruption);
  void Failed(int64_t camera, CameraError error);

 private:
  std::shared_ptr<MainThread> main_thread_;
  std::shared_ptr<ZxCameraFlutterApi> api_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_EVENTS_H_
