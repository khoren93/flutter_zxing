//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <zx_camera/zx_camera_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) zx_camera_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "ZxCameraPlugin");
  zx_camera_plugin_register_with_registrar(zx_camera_registrar);
}
