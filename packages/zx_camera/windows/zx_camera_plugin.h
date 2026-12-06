#ifndef ZX_CAMERA_ZX_CAMERA_PLUGIN_H_
#define ZX_CAMERA_ZX_CAMERA_PLUGIN_H_

#include <flutter/plugin_registrar_windows.h>

#include <memory>

#include "camera_host.h"
#include "threads.h"

namespace zx_camera {

/// The cameras of Windows.
class ZxCameraPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  explicit ZxCameraPlugin(flutter::PluginRegistrarWindows* registrar);
  ~ZxCameraPlugin() override;

  ZxCameraPlugin(const ZxCameraPlugin&) = delete;
  ZxCameraPlugin& operator=(const ZxCameraPlugin&) = delete;

 private:
  const std::shared_ptr<MainThread> main_thread_;
  std::unique_ptr<CameraHost> host_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_ZX_CAMERA_PLUGIN_H_
