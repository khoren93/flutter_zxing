#include "camera_events.h"

#include <utility>

namespace zx_camera {

namespace {

// Errors mean that nobody listens, as after a hot restart.
void Ignore(const FlutterError&) {}

}  // namespace

CameraEvents::CameraEvents(flutter::BinaryMessenger* messenger,
                           std::shared_ptr<MainThread> main_thread)
    : main_thread_(std::move(main_thread)),
      api_(std::make_shared<ZxCameraFlutterApi>(messenger)) {}

void CameraEvents::DevicesChanged(flutter::EncodableList devices) {
  main_thread_->Post([api = api_, devices = std::move(devices)] {
    api->DevicesChanged(devices, [] {}, Ignore);
  });
}

void CameraEvents::ViewChanged(int64_t camera, ViewMessage view) {
  main_thread_->Post([api = api_, camera, view = std::move(view)] {
    api->ViewChanged(camera, view, [] {}, Ignore);
  });
}

void CameraEvents::Interrupted(
    int64_t camera, std::optional<InterruptionMessage> interruption) {
  main_thread_->Post([api = api_, camera, interruption] {
    api->Interrupted(
        camera, interruption ? &*interruption : nullptr, [] {}, Ignore);
  });
}

void CameraEvents::Failed(int64_t camera, CameraError error) {
  main_thread_->Post([api = api_, camera, error = std::move(error)] {
    api->Failed(camera, error.code, &error.message, [] {}, Ignore);
  });
}

}  // namespace zx_camera
