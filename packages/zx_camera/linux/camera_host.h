#ifndef ZX_CAMERA_CAMERA_HOST_H_
#define ZX_CAMERA_CAMERA_HOST_H_

#include <flutter_linux/flutter_linux.h>

#include <functional>
#include <map>
#include <memory>
#include <optional>

#include "camera.h"
#include "camera_events.h"
#include "devices.h"
#include "messages.g.h"
#include "threads.h"

namespace zx_camera {

/// Answers the calls of Dart, on the platform thread, with what the queue of
/// the cameras does.
class CameraHost {
 public:
  /// On the platform thread.
  CameraHost(FlBinaryMessenger* messenger, FlTextureRegistrar* textures,
             std::shared_ptr<MainThread> main_thread);
  ~CameraHost();

  CameraHost(const CameraHost&) = delete;
  CameraHost& operator=(const CameraHost&) = delete;

  /// The calls of Dart, with the host as their user data.
  static const ZxCameraZxCameraHostApiVTable kCalls;

  /// The engine is going: closes the cameras, and waits for them.
  void Detach();

  /// An answer to Dart, on the platform thread: none or an error.
  class Reply {
   public:
    using Ok = void (*)(ZxCameraZxCameraHostApiResponseHandle*);
    using Error = void (*)(ZxCameraZxCameraHostApiResponseHandle*, const gchar*,
                           const gchar*, FlValue*);

    Reply(ZxCameraZxCameraHostApiResponseHandle* handle, Ok ok, Error error);

    void operator()(const std::optional<CameraError>& error) const;

    ZxCameraZxCameraHostApiResponseHandle* handle() const;

   private:
    std::shared_ptr<GObject> handle_;
    Ok ok_;
    Error error_;
  };

  void Reset(Reply reply);
  void Devices(Reply reply);
  /// On the platform thread: asks the user through the portal, or answers
  /// what the nodes of the cameras allow.
  void RequestPermission(Reply reply);
  void WatchDevices(bool watch);
  void Open(int64_t camera, ZxCameraOpenMessage* message, Reply reply);
  void Start(int64_t camera, Reply reply);
  void Stop(int64_t camera, Reply reply);
  void Close(int64_t camera, Reply reply);
  void SetFrames(int64_t camera, bool wanted);
  /// Of the controls that webcams have none of: answers whether it is open.
  void Nothing(int64_t camera, Reply reply);

 private:
  // Of the queue of the cameras.
  /// Connects to PipeWire if it is not: through the portal once the user lets
  /// the app have the cameras, otherwise for those only libcamera drives.
  void Connect();
  void CloseAll();
  void Keep(int64_t number, std::shared_ptr<Camera> camera);
  void OnDevicesChanged();

  /// Runs `call` on the queue with the camera, and answers on the platform
  /// thread: a camera that is not open is an error.
  void With(int64_t number, Reply reply, std::function<void(Camera&)> call);

  /// Answers on the platform thread, after what Dart was told before.
  void Answer(Reply reply, std::optional<CameraError> error);

  const std::shared_ptr<MainThread> main_thread_;
  FlTextureRegistrar* const textures_;
  const std::shared_ptr<CameraEvents> events_;
  TaskQueue queue_;
  std::unique_ptr<DeviceWatcher> watcher_;
  bool detached_ = false;
  /// Whether the cameras come through the portal.
  const bool portal_;
  /// Of the platform thread: gone with the host, for answers of the portal
  /// that come later.
  std::shared_ptr<CameraHost*> self_;

  // Of the queue.
  std::map<int64_t, std::shared_ptr<Camera>> cameras_;
  Sources sources_;
  /// Whether the daemon of PipeWire was tried, outside the portal.
  bool tried_pipewire_ = false;
  bool watching_ = false;
  bool devices_check_due_ = false;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_HOST_H_
