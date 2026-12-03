#ifndef FLUTTER_PLUGIN_ZX_CAMERA_PLUGIN_H_
#define FLUTTER_PLUGIN_ZX_CAMERA_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

#include "messages.g.h"

namespace zx_camera {

class ZxCameraPlugin : public flutter::Plugin, public ZxCameraPluginApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  ZxCameraPlugin();

  virtual ~ZxCameraPlugin();

  // Disallow copy and assign.
  ZxCameraPlugin(const ZxCameraPlugin&) = delete;
  ZxCameraPlugin& operator=(const ZxCameraPlugin&) = delete;

  ErrorOr<std::string> GetPlatformVersion() override;
};

}  // namespace zx_camera

#endif  // FLUTTER_PLUGIN_ZX_CAMERA_PLUGIN_H_
