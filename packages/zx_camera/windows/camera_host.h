#ifndef ZX_CAMERA_CAMERA_HOST_H_
#define ZX_CAMERA_CAMERA_HOST_H_

#include <flutter/plugin_registrar_windows.h>

#include <map>
#include <memory>

#include "camera.h"
#include "camera_events.h"
#include "devices.h"
#include "messages.g.h"
#include "threads.h"

namespace zx_camera {

/// Answers the calls of Dart, on the platform thread, with what the queue of
/// the cameras does.
class CameraHost : public ZxCameraHostApi {
 public:
  CameraHost(flutter::PluginRegistrarWindows* registrar,
             std::shared_ptr<MainThread> main_thread);
  ~CameraHost() override;

  CameraHost(const CameraHost&) = delete;
  CameraHost& operator=(const CameraHost&) = delete;

  /// The engine is going: closes the cameras, and waits for them.
  void Detach();

  void Reset(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void Devices(std::function<void(ErrorOr<flutter::EncodableList> reply)>
                   result) override;
  std::optional<FlutterError> WatchDevices(bool watch) override;
  ErrorOr<PermissionMessage> CheckPermission() override;
  void RequestPermission(
      std::function<void(ErrorOr<PermissionMessage> reply)> result) override;
  void OpenSettings(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void Open(int64_t camera, const OpenMessage& message,
            std::function<void(ErrorOr<OpenedMessage> reply)> result) override;
  void Start(
      int64_t camera, const ControlsMessage& controls,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void Stop(
      int64_t camera,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void Close(
      int64_t camera,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  std::optional<FlutterError> SetFrames(int64_t camera, bool wanted) override;
  void SetZoom(
      int64_t camera, double zoom,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void SetTorch(
      int64_t camera, bool on,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void SetExposureOffset(
      int64_t camera, double offset,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void FocusAt(
      int64_t camera, const PointMessage& point, bool lock,
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void ResetFocus(
      int64_t camera,
      std::function<void(std::optional<FlutterError> reply)> result) override;

 private:
  using Reply = std::function<void(std::optional<FlutterError> reply)>;

  // Of the queue of the cameras.
  void CloseAll();
  void Keep(int64_t number, std::shared_ptr<Camera> camera);
  void OnDevicesChanged();

  /// Runs `call` on the queue with the camera, and answers on the platform
  /// thread: a camera that is not open is an error.
  void With(int64_t number, Reply result, std::function<void(Camera&)> call);

  /// Answers on the platform thread, after what Dart was told before.
  void Answer(Reply result, std::optional<CameraError> error);

  flutter::PluginRegistrarWindows* const registrar_;
  const std::shared_ptr<MainThread> main_thread_;
  const std::shared_ptr<CameraEvents> events_;
  TaskQueue queue_;
  std::unique_ptr<DeviceWatcher> watcher_;

  // Of the queue.
  std::map<int64_t, std::shared_ptr<Camera>> cameras_;
  bool watching_ = false;
  bool devices_check_due_ = false;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_HOST_H_
