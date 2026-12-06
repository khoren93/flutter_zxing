#include "include/zx_camera/zx_camera_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "zx_camera_plugin.h"

void ZxCameraPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  zx_camera::ZxCameraPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
