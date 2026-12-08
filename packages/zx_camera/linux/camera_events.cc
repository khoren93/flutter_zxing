#include "camera_events.h"

#include <utility>

namespace zx_camera {

namespace {

/// Holds a reference of `object` for a task of the platform thread.
std::shared_ptr<GObject> Hold(gpointer object) {
  return std::shared_ptr<GObject>(G_OBJECT(object), g_object_unref);
}

}  // namespace

struct CameraEvents::Messenger {
  explicit Messenger(FlBinaryMessenger* messenger) {
    g_weak_ref_init(&ref, messenger);
  }
  ~Messenger() { g_weak_ref_clear(&ref); }

  GWeakRef ref;
};

CameraEvents::CameraEvents(FlBinaryMessenger* messenger,
                           std::shared_ptr<MainThread> main_thread)
    : main_thread_(std::move(main_thread)),
      messenger_(std::make_shared<Messenger>(messenger)) {}

CameraEvents::~CameraEvents() = default;

void CameraEvents::Post(
    std::function<void(ZxCameraZxCameraFlutterApi* api)> call) {
  main_thread_->Post([messenger = messenger_, call = std::move(call)] {
    g_autoptr(GObject) strong = G_OBJECT(g_weak_ref_get(&messenger->ref));
    if (strong == nullptr) return;
    g_autoptr(ZxCameraZxCameraFlutterApi) api =
        zx_camera_zx_camera_flutter_api_new(FL_BINARY_MESSENGER(strong),
                                            nullptr);
    call(api);
  });
}

// Errors of the calls mean that nobody listens, as after a hot restart: the
// answers are let go of unread.

#define ZX_CAMERA_DONE(name)                                         \
  [](GObject* api, GAsyncResult* result, gpointer) {                 \
    g_autoptr(GObject) response =                                    \
        G_OBJECT(zx_camera_zx_camera_flutter_api_##name##_finish(    \
            ZX_CAMERA_ZX_CAMERA_FLUTTER_API(api), result, nullptr)); \
  }

void CameraEvents::DevicesChanged(FlValue* devices) {
  std::shared_ptr<FlValue> list(devices, fl_value_unref);
  Post([list](ZxCameraZxCameraFlutterApi* api) {
    zx_camera_zx_camera_flutter_api_devices_changed(
        api, list.get(), nullptr, ZX_CAMERA_DONE(devices_changed), nullptr);
  });
}

void CameraEvents::ViewChanged(int64_t camera, ZxCameraViewMessage* view) {
  Post([camera, view = Hold(view)](ZxCameraZxCameraFlutterApi* api) {
    zx_camera_zx_camera_flutter_api_view_changed(
        api, camera, ZX_CAMERA_VIEW_MESSAGE(view.get()), nullptr,
        ZX_CAMERA_DONE(view_changed), nullptr);
  });
}

void CameraEvents::Interrupted(
    int64_t camera, std::optional<ZxCameraInterruptionMessage> interruption) {
  Post([camera, interruption](ZxCameraZxCameraFlutterApi* api) {
    ZxCameraInterruptionMessage value =
        interruption.value_or(ZX_CAMERA_INTERRUPTION_MESSAGE_IN_USE);
    zx_camera_zx_camera_flutter_api_interrupted(
        api, camera, interruption ? &value : nullptr, nullptr,
        ZX_CAMERA_DONE(interrupted), nullptr);
  });
}

void CameraEvents::Failed(int64_t camera, CameraError error) {
  Post([camera, error = std::move(error)](ZxCameraZxCameraFlutterApi* api) {
    zx_camera_zx_camera_flutter_api_failed(api, camera, error.code,
                                           error.message.c_str(), nullptr,
                                           ZX_CAMERA_DONE(failed), nullptr);
  });
}

#undef ZX_CAMERA_DONE

}  // namespace zx_camera
