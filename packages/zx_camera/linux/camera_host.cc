#include "camera_host.h"

#include <utility>

#include "permission.h"
#include "pipewire.h"
#include "portal.h"
#include "preview_texture.h"

namespace zx_camera {

namespace {

using Handle = ZxCameraZxCameraHostApiResponseHandle;

/// How long to wait for the changes of one connection to end: a camera has
/// several nodes, and udev gives them to the user after they come.
constexpr std::chrono::milliseconds kDevicesSettle(300);

const CameraError kNotOpen{ZX_CAMERA_ERROR_MESSAGE_FAILED,
                           "The camera is not open."};

FlValue* MessagesOf(const std::vector<Device>& devices) {
  FlValue* list = fl_value_new_list();
  for (const Device& device : devices) {
    g_autoptr(ZxCameraDeviceMessage) message = devices::Message(device);
    fl_value_append_take(
        list, fl_value_new_custom_object(zx_camera_device_message_type_id,
                                         G_OBJECT(message)));
  }
  return list;
}

CameraHost* HostOf(gpointer data) { return static_cast<CameraHost*>(data); }

#define ZX_CAMERA_REPLY(handle, name)                                    \
  CameraHost::Reply(handle, zx_camera_zx_camera_host_api_respond_##name, \
                    zx_camera_zx_camera_host_api_respond_error_##name)

void OnReset(Handle* handle, gpointer data) {
  HostOf(data)->Reset(ZX_CAMERA_REPLY(handle, reset));
}

void OnDevices(Handle* handle, gpointer data) {
  // Answered with the list: no "ok" without it.
  HostOf(data)->Devices(CameraHost::Reply(
      handle, nullptr, zx_camera_zx_camera_host_api_respond_error_devices));
}

ZxCameraZxCameraHostApiWatchDevicesResponse* OnWatchDevices(gboolean watch,
                                                            gpointer data) {
  HostOf(data)->WatchDevices(watch);
  return zx_camera_zx_camera_host_api_watch_devices_response_new();
}

ZxCameraZxCameraHostApiCheckPermissionResponse* OnCheckPermission(gpointer) {
  return zx_camera_zx_camera_host_api_check_permission_response_new(
      permission::Check());
}

void OnRequestPermission(Handle* handle, gpointer data) {
  HostOf(data)->RequestPermission(CameraHost::Reply(
      handle, nullptr,
      zx_camera_zx_camera_host_api_respond_error_request_permission));
}

void OnOpenSettings(Handle* handle, gpointer) {
  zx_camera_zx_camera_host_api_respond_error_open_settings(
      handle, "unsupported",
      "Linux has no settings that let an app use the camera: the user must be "
      "in the group of its node, often \"video\".",
      nullptr);
}

void OnOpen(int64_t camera, ZxCameraOpenMessage* message, Handle* handle,
            gpointer data) {
  HostOf(data)->Open(
      camera, message,
      CameraHost::Reply(handle, nullptr,
                        zx_camera_zx_camera_host_api_respond_error_open));
}

void OnStart(int64_t camera, ZxCameraControlsMessage*, Handle* handle,
             gpointer data) {
  // Webcams have no zoom, torch, exposure or focus that the device message
  // offers: nothing of the controls to set.
  HostOf(data)->Start(camera, ZX_CAMERA_REPLY(handle, start));
}

void OnStop(int64_t camera, Handle* handle, gpointer data) {
  HostOf(data)->Stop(camera, ZX_CAMERA_REPLY(handle, stop));
}

void OnClose(int64_t camera, Handle* handle, gpointer data) {
  HostOf(data)->Close(camera, ZX_CAMERA_REPLY(handle, close));
}

ZxCameraZxCameraHostApiSetFramesResponse* OnSetFrames(int64_t camera,
                                                      gboolean wanted,
                                                      gpointer data) {
  HostOf(data)->SetFrames(camera, wanted);
  return zx_camera_zx_camera_host_api_set_frames_response_new();
}

void OnSetZoom(int64_t camera, double, Handle* handle, gpointer data) {
  HostOf(data)->Nothing(camera, ZX_CAMERA_REPLY(handle, set_zoom));
}

void OnSetTorch(int64_t camera, gboolean, Handle* handle, gpointer data) {
  HostOf(data)->Nothing(camera, ZX_CAMERA_REPLY(handle, set_torch));
}

void OnSetExposureOffset(int64_t camera, double, Handle* handle,
                         gpointer data) {
  HostOf(data)->Nothing(camera, ZX_CAMERA_REPLY(handle, set_exposure_offset));
}

void OnFocusAt(int64_t camera, ZxCameraPointMessage*, gboolean, Handle* handle,
               gpointer data) {
  HostOf(data)->Nothing(camera, ZX_CAMERA_REPLY(handle, focus_at));
}

void OnResetFocus(int64_t camera, Handle* handle, gpointer data) {
  HostOf(data)->Nothing(camera, ZX_CAMERA_REPLY(handle, reset_focus));
}

#undef ZX_CAMERA_REPLY

}  // namespace

const ZxCameraZxCameraHostApiVTable CameraHost::kCalls = {
    OnReset,
    OnDevices,
    OnWatchDevices,
    OnCheckPermission,
    OnRequestPermission,
    OnOpenSettings,
    OnOpen,
    OnStart,
    OnStop,
    OnClose,
    OnSetFrames,
    OnSetZoom,
    OnSetTorch,
    OnSetExposureOffset,
    OnFocusAt,
    OnResetFocus,
};

// Replies.

CameraHost::Reply::Reply(Handle* handle, Ok ok, Error error)
    : handle_(G_OBJECT(g_object_ref(handle)), g_object_unref),
      ok_(ok),
      error_(error) {}

void CameraHost::Reply::operator()(
    const std::optional<CameraError>& error) const {
  if (error) {
    error_(handle(), error->CodeName(), error->message.c_str(), nullptr);
  } else if (ok_ != nullptr) {
    ok_(handle());
  }
}

Handle* CameraHost::Reply::handle() const {
  return reinterpret_cast<Handle*>(handle_.get());
}

// The host.

CameraHost::CameraHost(FlBinaryMessenger* messenger,
                       FlTextureRegistrar* textures,
                       std::shared_ptr<MainThread> main_thread)
    : main_thread_(std::move(main_thread)),
      textures_(FL_TEXTURE_REGISTRAR(g_object_ref(textures))),
      events_(std::make_shared<CameraEvents>(messenger, main_thread_)),
      portal_(portal::IsUsed() && PipeWire::IsAvailable()),
      self_(std::make_shared<CameraHost*>(this)) {
  sources_.v4l2 = !portal_;
  // Always: an open camera fails when it is disconnected, also while it is
  // off.
  watcher_ = std::make_unique<DeviceWatcher>(
      [this] { queue_.Post([this] { OnDevicesChanged(); }); });
  queue_.Post([this] { Connect(); });
}

CameraHost::~CameraHost() {
  Detach();
  main_thread_->Close();
  g_object_unref(textures_);
}

void CameraHost::Detach() {
  if (detached_) return;
  detached_ = true;
  self_.reset();
  watcher_.reset();
  queue_.Sync([this] {
    CloseAll();
    // Its thread tells nothing any more.
    sources_.pipewire.reset();
  });
  queue_.Stop();
}

void CameraHost::Connect() {
  if (sources_.pipewire && sources_.pipewire->IsConnected()) return;
  auto on_change = [this] { queue_.Post([this] { OnDevicesChanged(); }); };
  if (portal_) {
    sources_.pipewire.reset();
    const int fd = portal::OpenPipeWire();
    if (fd >= 0) {
      sources_.pipewire =
          PipeWire::Connect(fd, PipeWire::Which::kAll, std::move(on_change));
    }
    sources_.portal_unopened = !sources_.pipewire;
    return;
  }
  // Once, and again when the daemon went: it comes back with the session.
  if (tried_pipewire_ && !sources_.pipewire) return;
  tried_pipewire_ = true;
  sources_.pipewire =
      PipeWire::Connect(-1, PipeWire::Which::kLibcamera, std::move(on_change));
}

void CameraHost::RequestPermission(Reply reply) {
  if (!portal_) {
    // Linux does not ask: the groups of the user say.
    zx_camera_zx_camera_host_api_respond_request_permission(
        reply.handle(), permission::Check());
    return;
  }
  std::weak_ptr<CameraHost*> weak = self_;
  portal::Request([weak, reply](ZxCameraPermissionMessage permission) {
    zx_camera_zx_camera_host_api_respond_request_permission(reply.handle(),
                                                            permission);
    auto self = weak.lock();
    if (!self || permission != ZX_CAMERA_PERMISSION_MESSAGE_GRANTED) return;
    // The cameras of the portal, which stood for by one until now.
    CameraHost* host = *self;
    host->queue_.Post([host] { host->OnDevicesChanged(); });
  });
}

void CameraHost::CloseAll() {
  auto cameras = std::move(cameras_);
  cameras_.clear();
  for (auto& [number, camera] : cameras) camera->Close();
}

void CameraHost::Keep(int64_t number, std::shared_ptr<Camera> camera) {
  camera->on_disposed = [this, number] {
    const auto found = cameras_.find(number);
    if (found == cameras_.end()) return;
    std::shared_ptr<Camera> camera = found->second;
    cameras_.erase(found);
    camera->Close();
  };
  cameras_[number] = std::move(camera);
}

void CameraHost::OnDevicesChanged() {
  if (devices_check_due_) return;
  devices_check_due_ = true;
  queue_.PostAfter(kDevicesSettle, [this] {
    devices_check_due_ = false;
    Connect();
    const std::vector<Device> all = devices::All(sources_);
    for (auto& [number, camera] : cameras_) camera->DevicesChanged(all);
    if (watching_) events_->DevicesChanged(MessagesOf(all));
  });
}

void CameraHost::Answer(Reply reply, std::optional<CameraError> error) {
  main_thread_->Post(
      [reply = std::move(reply), error = std::move(error)] { reply(error); });
}

void CameraHost::With(int64_t number, Reply reply,
                      std::function<void(Camera&)> call) {
  queue_.Post([this, number, reply = std::move(reply), call = std::move(call)] {
    const auto found = cameras_.find(number);
    if (found == cameras_.end()) {
      Answer(reply, kNotOpen);
      return;
    }
    call(*found->second);
    Answer(reply, std::nullopt);
  });
}

void CameraHost::Reset(Reply reply) {
  queue_.Post([this, reply = std::move(reply)] {
    CloseAll();
    Answer(reply, std::nullopt);
  });
}

void CameraHost::Devices(Reply reply) {
  queue_.Post([this, reply = std::move(reply)] {
    Connect();
    std::shared_ptr<FlValue> list(MessagesOf(devices::All(sources_)),
                                  fl_value_unref);
    main_thread_->Post([reply, list] {
      zx_camera_zx_camera_host_api_respond_devices(reply.handle(), list.get());
    });
  });
}

void CameraHost::WatchDevices(bool watch) {
  queue_.Post([this, watch] { watching_ = watch; });
}

void CameraHost::Open(int64_t number, ZxCameraOpenMessage* message,
                      Reply reply) {
  std::shared_ptr<PreviewTexture> texture;
  if (zx_camera_open_message_get_preview(message)) {
    const Core* core = Core::Find();
    if (core != nullptr) {
      texture = PreviewTexture::Create(textures_, core, main_thread_);
    }
    if (!texture) {
      reply(CameraError{ZX_CAMERA_ERROR_MESSAGE_FAILED,
                        "The preview could not be made."});
      return;
    }
  }
  std::shared_ptr<GObject> held(G_OBJECT(g_object_ref(message)),
                                g_object_unref);
  queue_.Post([this, number, held, texture, reply = std::move(reply)] {
    CameraError error;
    Connect();
    std::shared_ptr<Camera> camera =
        Camera::Open(number, ZX_CAMERA_OPEN_MESSAGE(held.get()), sources_,
                     texture, events_, &queue_, &error);
    if (!camera) {
      if (texture) texture->Unregister();
      Answer(reply, error);
      return;
    }
    Keep(number, camera);
    std::shared_ptr<GObject> opened(G_OBJECT(camera->Opened()), g_object_unref);
    main_thread_->Post([reply, opened] {
      zx_camera_zx_camera_host_api_respond_open(
          reply.handle(), ZX_CAMERA_OPENED_MESSAGE(opened.get()));
    });
  });
}

void CameraHost::Start(int64_t number, Reply reply) {
  queue_.Post([this, number, reply = std::move(reply)] {
    const auto found = cameras_.find(number);
    if (found == cameras_.end()) {
      Answer(reply, kNotOpen);
      return;
    }
    found->second->Start([this, reply](std::optional<CameraError> error) {
      Answer(reply, std::move(error));
    });
  });
}

void CameraHost::Stop(int64_t number, Reply reply) {
  With(number, std::move(reply), [](Camera& camera) { camera.Stop(); });
}

void CameraHost::Close(int64_t number, Reply reply) {
  queue_.Post([this, number, reply = std::move(reply)] {
    const auto found = cameras_.find(number);
    if (found != cameras_.end()) {
      std::shared_ptr<Camera> camera = found->second;
      cameras_.erase(found);
      camera->Close();
    }
    Answer(reply, std::nullopt);
  });
}

void CameraHost::SetFrames(int64_t number, bool wanted) {
  queue_.Post([this, number, wanted] {
    const auto found = cameras_.find(number);
    if (found != cameras_.end()) found->second->SetFrames(wanted);
  });
}

void CameraHost::Nothing(int64_t number, Reply reply) {
  With(number, std::move(reply), [](Camera&) {});
}

}  // namespace zx_camera
