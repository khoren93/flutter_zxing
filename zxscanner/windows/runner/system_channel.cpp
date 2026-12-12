#include "system_channel.h"

#include <flutter/standard_method_codec.h>
#include <mmsystem.h>
#include <wlanapi.h>

#include <atomic>
#include <string>
#include <thread>

namespace {

constexpr LPARAM kJoined = 0;
constexpr LPARAM kFailed = 1;

// How long a join may take before it counts as failed.
constexpr DWORD kJoinTimeoutMs = 30000;

struct JoinRequest {
  std::string ssid;
  std::string password;
  std::string security;
  bool hidden = false;
};

std::wstring Widen(const std::string& utf8) {
  if (utf8.empty()) {
    return std::wstring();
  }
  const int size = MultiByteToWideChar(CP_UTF8, 0, utf8.data(),
                                       static_cast<int>(utf8.size()), nullptr, 0);
  std::wstring wide(static_cast<size_t>(size), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                      wide.data(), size);
  return wide;
}

std::wstring XmlEscape(const std::wstring& text) {
  std::wstring out;
  for (const wchar_t c : text) {
    switch (c) {
      case L'&':
        out += L"&amp;";
        break;
      case L'<':
        out += L"&lt;";
        break;
      case L'>':
        out += L"&gt;";
        break;
      case L'"':
        out += L"&quot;";
        break;
      case L'\'':
        out += L"&apos;";
        break;
      default:
        out += c;
    }
  }
  return out;
}

std::wstring Hex(const std::string& bytes) {
  static const wchar_t kDigits[] = L"0123456789ABCDEF";
  std::wstring hex;
  for (const unsigned char b : bytes) {
    hex += kDigits[b >> 4];
    hex += kDigits[b & 15];
  }
  return hex;
}

// The network as a WLAN profile: the SSID in hex too, so any name works.
std::wstring ProfileXml(const JoinRequest& r) {
  const std::wstring name = XmlEscape(Widen(r.ssid));
  std::wstring authentication = L"WPA2PSK";
  std::wstring encryption = L"AES";
  std::wstring key_type = L"passPhrase";
  if (r.security == "none") {
    authentication = L"open";
    encryption = L"none";
    key_type.clear();
  } else if (r.security == "wep") {
    authentication = L"open";
    encryption = L"WEP";
    key_type = L"networkKey";
  } else if (r.security == "wpa3") {
    authentication = L"WPA3SAE";
  }
  std::wstring xml = L"<?xml version=\"1.0\"?>";
  xml += L"<WLANProfile xmlns=\"http://www.microsoft.com/networking/WLAN/profile/v1\">";
  xml += L"<name>" + name + L"</name>";
  xml += L"<SSIDConfig><SSID><hex>" + Hex(r.ssid) + L"</hex><name>" + name +
         L"</name></SSID>";
  xml += std::wstring(L"<nonBroadcast>") + (r.hidden ? L"true" : L"false") +
         L"</nonBroadcast></SSIDConfig>";
  xml += L"<connectionType>ESS</connectionType><connectionMode>auto</connectionMode>";
  xml += L"<MSM><security><authEncryption><authentication>" + authentication +
         L"</authentication><encryption>" + encryption +
         L"</encryption><useOneX>false</useOneX></authEncryption>";
  if (!key_type.empty()) {
    xml += L"<sharedKey><keyType>" + key_type +
           L"</keyType><protected>false</protected><keyMaterial>" +
           XmlEscape(Widen(r.password)) + L"</keyMaterial></sharedKey>";
  }
  xml += L"</security></MSM></WLANProfile>";
  return xml;
}

// What the WLAN service says about the join, for the waiting thread.
struct JoinWait {
  HANDLE done = nullptr;
  std::wstring profile;
  std::atomic<LPARAM> outcome{kFailed};
};

void WINAPI OnWlanNotification(PWLAN_NOTIFICATION_DATA data, PVOID context) {
  auto* wait = static_cast<JoinWait*>(context);
  if (data == nullptr || wait == nullptr ||
      data->NotificationSource != WLAN_NOTIFICATION_SOURCE_ACM) {
    return;
  }
  const DWORD code = data->NotificationCode;
  const DWORD complete =
      static_cast<DWORD>(wlan_notification_acm_connection_complete);
  const DWORD attempt_failed =
      static_cast<DWORD>(wlan_notification_acm_connection_attempt_fail);
  if (code != complete && code != attempt_failed) {
    return;
  }
  const auto* info =
      static_cast<const WLAN_CONNECTION_NOTIFICATION_DATA*>(data->pData);
  if (info == nullptr || wait->profile != info->strProfileName) {
    return;
  }
  const bool joined =
      code == complete && info->wlanReasonCode == WLAN_REASON_CODE_SUCCESS;
  wait->outcome = joined ? kJoined : kFailed;
  SetEvent(wait->done);
}

// Saves the network as a profile of the first Wi-Fi adapter and joins it;
// runs on its own thread and waits for the WLAN service's answer.
LPARAM JoinWifi(const JoinRequest& request) {
  HANDLE client = nullptr;
  DWORD version = 0;
  if (WlanOpenHandle(2, nullptr, &version, &client) != ERROR_SUCCESS) {
    return kFailed;
  }
  JoinWait wait;
  wait.done = CreateEventW(nullptr, TRUE, FALSE, nullptr);
  wait.profile = Widen(request.ssid);
  LPARAM outcome = kFailed;
  PWLAN_INTERFACE_INFO_LIST interfaces = nullptr;
  if (wait.done != nullptr &&
      WlanEnumInterfaces(client, nullptr, &interfaces) == ERROR_SUCCESS &&
      interfaces->dwNumberOfItems > 0) {
    const GUID adapter = interfaces->InterfaceInfo[0].InterfaceGuid;
    const std::wstring xml = ProfileXml(request);
    DWORD reason = 0;
    if (WlanSetProfile(client, &adapter, 0, xml.c_str(), nullptr, TRUE,
                       nullptr, &reason) == ERROR_SUCCESS &&
        WlanRegisterNotification(client, WLAN_NOTIFICATION_SOURCE_ACM, TRUE,
                                 OnWlanNotification, &wait, nullptr,
                                 nullptr) == ERROR_SUCCESS) {
      WLAN_CONNECTION_PARAMETERS params = {};
      params.wlanConnectionMode = wlan_connection_mode_profile;
      params.strProfile = wait.profile.c_str();
      params.dot11BssType = dot11_BSS_type_infrastructure;
      if (WlanConnect(client, &adapter, &params, nullptr) == ERROR_SUCCESS &&
          WaitForSingleObject(wait.done, kJoinTimeoutMs) == WAIT_OBJECT_0) {
        outcome = wait.outcome;
      }
      WlanRegisterNotification(client, WLAN_NOTIFICATION_SOURCE_NONE, TRUE,
                               nullptr, nullptr, nullptr, nullptr);
    }
  }
  if (interfaces != nullptr) {
    WlanFreeMemory(interfaces);
  }
  // Waits for any callback still running, before |wait| goes.
  WlanCloseHandle(client, nullptr);
  if (wait.done != nullptr) {
    CloseHandle(wait.done);
  }
  return outcome;
}

// Whether this computer has a Wi-Fi adapter the WLAN service runs.
bool HasWifi() {
  HANDLE client = nullptr;
  DWORD version = 0;
  if (WlanOpenHandle(2, nullptr, &version, &client) != ERROR_SUCCESS) {
    return false;
  }
  PWLAN_INTERFACE_INFO_LIST interfaces = nullptr;
  bool found = false;
  if (WlanEnumInterfaces(client, nullptr, &interfaces) == ERROR_SUCCESS) {
    found = interfaces->dwNumberOfItems > 0;
    WlanFreeMemory(interfaces);
  }
  WlanCloseHandle(client, nullptr);
  return found;
}

std::string StringArgument(const flutter::EncodableMap& args, const char* key) {
  const auto it = args.find(flutter::EncodableValue(key));
  if (it == args.end()) {
    return std::string();
  }
  const auto* value = std::get_if<std::string>(&it->second);
  return value == nullptr ? std::string() : *value;
}

}  // namespace

SystemChannel::SystemChannel(flutter::BinaryMessenger* messenger, HWND window)
    : window_(window) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "zxscanner/system",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<Result> result) {
        Handle(call, std::move(result));
      });
}

SystemChannel::~SystemChannel() {
  PlaySound(nullptr, nullptr, 0);
  channel_->SetMethodCallHandler(nullptr);
}

void SystemChannel::Handle(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<Result> result) {
  if (call.method_name() == "abilities") {
    result->Success(flutter::EncodableValue(flutter::EncodableMap{
        {flutter::EncodableValue("wifi"), flutter::EncodableValue(HasWifi())},
        {flutter::EncodableValue("esim"), flutter::EncodableValue(false)},
    }));
    return;
  }
  if (call.method_name() == "loadSounds") {
    // Loaded once: a sound playing keeps reading its bytes.
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (args != nullptr && sounds_.empty()) {
      const auto sounds = args->find(flutter::EncodableValue("sounds"));
      const auto* map = sounds == args->end()
                            ? nullptr
                            : std::get_if<flutter::EncodableMap>(&sounds->second);
      if (map != nullptr) {
        for (const auto& [name, wav] : *map) {
          const auto* key = std::get_if<std::string>(&name);
          const auto* bytes = std::get_if<std::vector<uint8_t>>(&wav);
          if (key != nullptr && bytes != nullptr) {
            sounds_[*key] = *bytes;
          }
        }
      }
    }
    result->Success();
    return;
  }
  if (call.method_name() == "playSound") {
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    const auto it = args == nullptr ? sounds_.end()
                                    : sounds_.find(StringArgument(*args, "name"));
    if (it != sounds_.end()) {
      PlaySound(reinterpret_cast<LPCWSTR>(it->second.data()), nullptr,
                SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
    }
    result->Success();
    return;
  }
  if (call.method_name() == "joinWifi") {
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (args == nullptr) {
      result->Success(flutter::EncodableValue("failed"));
      return;
    }
    JoinRequest request;
    request.ssid = StringArgument(*args, "ssid");
    request.password = StringArgument(*args, "password");
    request.security = StringArgument(*args, "security");
    const auto hidden = args->find(flutter::EncodableValue("hidden"));
    if (hidden != args->end()) {
      const auto* value = std::get_if<bool>(&hidden->second);
      request.hidden = value != nullptr && *value;
    }
    const WPARAM id = next_id_++;
    pending_[id] = std::move(result);
    const HWND window = window_;
    // The join waits for the network: off the window's thread, answered
    // back on it through the window's messages.
    std::thread([request, id, window]() {
      PostMessage(window, kJoinDoneMessage, id, JoinWifi(request));
    }).detach();
    return;
  }
  result->NotImplemented();
}

bool SystemChannel::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (message != kJoinDoneMessage) {
    return false;
  }
  const auto it = pending_.find(wparam);
  if (it != pending_.end()) {
    it->second->Success(
        flutter::EncodableValue(lparam == kJoined ? "joined" : "failed"));
    pending_.erase(it);
  }
  return true;
}
