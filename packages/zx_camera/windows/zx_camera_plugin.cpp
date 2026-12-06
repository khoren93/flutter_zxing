#include "zx_camera_plugin.h"

#include <mfapi.h>

namespace zx_camera {

void ZxCameraPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  registrar->AddPlugin(std::make_unique<ZxCameraPlugin>(registrar));
}

ZxCameraPlugin::ZxCameraPlugin(flutter::PluginRegistrarWindows* registrar)
    : main_thread_(std::make_shared<MainThread>()) {
  // Never shut down: tasks of the app may hold frames of Media Foundation
  // after the plugin is gone, and let go of them then.
  MFStartup(MF_VERSION, MFSTARTUP_LITE);
  host_ = std::make_unique<CameraHost>(registrar, main_thread_);
  ZxCameraHostApi::SetUp(registrar->messenger(), host_.get());
}

ZxCameraPlugin::~ZxCameraPlugin() {
  // The window is closing, the engine is about to stop: the cameras are
  // closed before it does, which lets go of them for other apps. The handlers
  // of the messages go with the engine, as in the plugins of Flutter: taking
  // them away here crashes Flutter 3.50 in flutter_windows.dll.
  host_->Detach();
  main_thread_->Close();
}

}  // namespace zx_camera
