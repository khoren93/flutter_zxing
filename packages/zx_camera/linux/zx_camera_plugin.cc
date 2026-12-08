#include "include/zx_camera/zx_camera_plugin.h"

#include <memory>

#include "camera_host.h"
#include "threads.h"

namespace {

/// The engine is going, and lets go of the handlers of the messages: the
/// cameras are closed before it does, which lets go of them for other apps.
void Free(gpointer host) { delete static_cast<zx_camera::CameraHost*>(host); }

}  // namespace

void zx_camera_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  auto* host = new zx_camera::CameraHost(
      messenger, fl_plugin_registrar_get_texture_registrar(registrar),
      std::make_shared<zx_camera::MainThread>());
  zx_camera_zx_camera_host_api_set_method_handlers(
      messenger, nullptr, &zx_camera::CameraHost::kCalls, host, Free);
}
