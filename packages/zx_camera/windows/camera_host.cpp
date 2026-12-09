#include "camera_host.h"

#include <wrl/client.h>

#include <utility>

#include "permission.h"
#include "preview_texture.h"

namespace zx_camera {

namespace {

/// How long to wait for the notifications of one connection to end: a camera
/// has several interfaces, each tells.
constexpr std::chrono::milliseconds kDevicesSettle(300);

const CameraError kNotOpen{ErrorMessage::kFailed, "The camera is not open."};

flutter::EncodableList MessagesOf(const std::vector<Device>& devices) {
  flutter::EncodableList list;
  for (const Device& device : devices) {
    list.push_back(flutter::CustomEncodableValue(devices::Message(device)));
  }
  return list;
}

}  // namespace

CameraHost::CameraHost(flutter::PluginRegistrarWindows* registrar,
                       std::shared_ptr<MainThread> main_thread)
    : registrar_(registrar),
      main_thread_(std::move(main_thread)),
      events_(std::make_shared<CameraEvents>(registrar->messenger(),
                                             main_thread_)) {
  // Always: an open camera fails when it is disconnected, also while it is
  // off.
  watcher_ = std::make_unique<DeviceWatcher>(
      [this] { queue_.Post([this] { OnDevicesChanged(); }); });
}

CameraHost::~CameraHost() { Detach(); }

void CameraHost::Detach() {
  watcher_.reset();
  queue_.Sync([this] { CloseAll(); });
  queue_.Stop();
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
    const std::vector<Device> all = devices::All();
    for (auto& [number, camera] : cameras_) camera->DevicesChanged(all);
    if (watching_) events_->DevicesChanged(MessagesOf(all));
  });
}

void CameraHost::Answer(Reply result, std::optional<CameraError> error) {
  main_thread_->Post([result = std::move(result), error = std::move(error)] {
    if (error) {
      result(error->ToPigeon());
    } else {
      result(std::nullopt);
    }
  });
}

void CameraHost::With(int64_t number, Reply result,
                      std::function<void(Camera&)> call) {
  queue_.Post(
      [this, number, result = std::move(result), call = std::move(call)] {
        const auto found = cameras_.find(number);
        if (found == cameras_.end()) {
          Answer(result, kNotOpen);
          return;
        }
        call(*found->second);
        Answer(result, std::nullopt);
      });
}

void CameraHost::Reset(Reply result) {
  queue_.Post([this, result = std::move(result)] {
    CloseAll();
    Answer(result, std::nullopt);
  });
}

void CameraHost::Devices(
    std::function<void(ErrorOr<flutter::EncodableList> reply)> result) {
  queue_.Post([this, result = std::move(result)] {
    main_thread_->Post(
        [result, list = MessagesOf(devices::All())] { result(list); });
  });
}

std::optional<FlutterError> CameraHost::WatchDevices(bool watch) {
  queue_.Post([this, watch] { watching_ = watch; });
  return std::nullopt;
}

ErrorOr<PermissionMessage> CameraHost::CheckPermission() {
  return permission::Check();
}

void CameraHost::RequestPermission(
    std::function<void(ErrorOr<PermissionMessage> reply)> result) {
  // Windows does not ask desktop apps: its settings say.
  result(permission::Check());
}

void CameraHost::OpenSettings(Reply result) {
  if (permission::OpenSettings()) {
    result(std::nullopt);
  } else {
    result(
        CameraError{ErrorMessage::kFailed, "The settings could not be opened."}
            .ToPigeon());
  }
}

void CameraHost::Open(
    int64_t number, const OpenMessage& message,
    std::function<void(ErrorOr<OpenedMessage> reply)> result) {
  std::shared_ptr<PreviewTexture> texture;
  if (message.preview()) {
    Microsoft::WRL::ComPtr<IDXGIAdapter> adapter;
    registrar_->GetGraphicsAdapter(&adapter);
    std::string error;
    texture = PreviewTexture::Create(registrar_->texture_registrar(),
                                     adapter.Get(), &error);
    if (!texture) {
      result(CameraError{ErrorMessage::kFailed, error}.ToPigeon());
      return;
    }
  }
  queue_.Post([this, number, message, texture, result = std::move(result)] {
    CameraError error;
    std::shared_ptr<Camera> camera =
        Camera::Open(number, message, texture, events_, &queue_, &error);
    if (!camera) {
      if (texture) texture->Unregister();
      main_thread_->Post([result, error] { result(error.ToPigeon()); });
      return;
    }
    Keep(number, camera);
    main_thread_->Post([result, opened = camera->Opened()] { result(opened); });
  });
}

void CameraHost::Start(int64_t number, const ControlsMessage& controls,
                       Reply result) {
  // Webcams have no zoom, torch, exposure or focus that the device message
  // offers: nothing of the controls to set.
  queue_.Post([this, number, result = std::move(result)] {
    const auto found = cameras_.find(number);
    if (found == cameras_.end()) {
      Answer(result, kNotOpen);
      return;
    }
    found->second->Start([this, result](std::optional<CameraError> error) {
      Answer(result, std::move(error));
    });
  });
}

void CameraHost::Stop(int64_t number, Reply result) {
  With(number, std::move(result), [](Camera& camera) { camera.Stop(); });
}

void CameraHost::Close(int64_t number, Reply result) {
  queue_.Post([this, number, result = std::move(result)] {
    const auto found = cameras_.find(number);
    if (found != cameras_.end()) {
      std::shared_ptr<Camera> camera = found->second;
      cameras_.erase(found);
      camera->Close();
    }
    Answer(result, std::nullopt);
  });
}

std::optional<FlutterError> CameraHost::SetFrames(int64_t number, bool wanted) {
  queue_.Post([this, number, wanted] {
    const auto found = cameras_.find(number);
    if (found != cameras_.end()) found->second->SetFrames(wanted);
  });
  return std::nullopt;
}

void CameraHost::SetZoom(int64_t number, double, Reply result) {
  With(number, std::move(result), [](Camera&) {});
}

void CameraHost::SetTorch(int64_t number, bool, Reply result) {
  With(number, std::move(result), [](Camera&) {});
}

void CameraHost::SetExposureOffset(int64_t number, double, Reply result) {
  With(number, std::move(result), [](Camera&) {});
}

void CameraHost::FocusAt(int64_t number, const PointMessage&, bool,
                         Reply result) {
  With(number, std::move(result), [](Camera&) {});
}

void CameraHost::ResetFocus(int64_t number, Reply result) {
  With(number, std::move(result), [](Camera&) {});
}

}  // namespace zx_camera
