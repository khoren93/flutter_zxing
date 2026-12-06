#include "permission.h"

// clang-format off
#include <windows.h>
// clang-format on

#include <shellapi.h>

#include <string>

namespace zx_camera {
namespace permission {

namespace {

constexpr wchar_t kStore[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager"
    L"\\ConsentStore\\webcam";

/// Whether the setting is "Deny". One that is not there allows.
bool Denies(HKEY root, const std::wstring& key) {
  wchar_t value[16] = {};
  DWORD size = sizeof value;
  if (RegGetValueW(root, key.c_str(), L"Value", RRF_RT_REG_SZ, nullptr, value,
                   &size) != ERROR_SUCCESS) {
    return false;
  }
  return _wcsicmp(value, L"Deny") == 0;
}

}  // namespace

PermissionMessage Check() {
  // The camera for all users of the device, the apps of this user, and the
  // desktop apps among them.
  const std::wstring store = kStore;
  if (Denies(HKEY_LOCAL_MACHINE, store) || Denies(HKEY_CURRENT_USER, store) ||
      Denies(HKEY_CURRENT_USER, store + L"\\NonPackaged")) {
    return PermissionMessage::kBlocked;
  }
  return PermissionMessage::kGranted;
}

bool OpenSettings() {
  const auto result = reinterpret_cast<INT_PTR>(
      ShellExecuteW(nullptr, L"open", L"ms-settings:privacy-webcam", nullptr,
                    nullptr, SW_SHOWNORMAL));
  return result > 32;
}

}  // namespace permission
}  // namespace zx_camera
