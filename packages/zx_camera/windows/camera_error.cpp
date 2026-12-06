#include "camera_error.h"

#include <mferror.h>

#include <cstdio>

namespace zx_camera {

namespace {

const char* CodeName(ErrorMessage code) {
  switch (code) {
    case ErrorMessage::kPermissionDenied:
      return "permissionDenied";
    case ErrorMessage::kNotFound:
      return "notFound";
    case ErrorMessage::kDisconnected:
      return "disconnected";
    case ErrorMessage::kUnsupported:
      return "unsupported";
    case ErrorMessage::kFailed:
      break;
  }
  return "failed";
}

ErrorMessage CodeOf(HRESULT result) {
  switch (result) {
    case E_ACCESSDENIED:
      return ErrorMessage::kPermissionDenied;
    case MF_E_VIDEO_RECORDING_DEVICE_INVALIDATED:
    case HRESULT_FROM_WIN32(ERROR_DEVICE_NOT_CONNECTED):
    case HRESULT_FROM_WIN32(ERROR_DEVICE_REMOVED):
    case HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND):
      return ErrorMessage::kDisconnected;
    case MF_E_INVALIDMEDIATYPE:
    case MF_E_TOPO_CODEC_NOT_FOUND:
    case MF_E_UNSUPPORTED_D3D_TYPE:
      return ErrorMessage::kUnsupported;
    default:
      return ErrorMessage::kFailed;
  }
}

}  // namespace

CameraError CameraError::Of(HRESULT result, const std::string& doing) {
  return CameraError{CodeOf(result), doing + ": " + Describe(result) + "."};
}

FlutterError CameraError::ToPigeon() const {
  return FlutterError(CodeName(code), message);
}

bool IsInUse(HRESULT result) {
  switch (result) {
    case MF_E_HW_MFT_FAILED_START_STREAMING:
    case MF_E_VIDEO_RECORDING_DEVICE_PREEMPTED:
    case MF_E_VIDEO_DEVICE_LOCKED:
    case HRESULT_FROM_WIN32(ERROR_SHARING_VIOLATION):
    case HRESULT_FROM_WIN32(ERROR_BUSY):
      return true;
    default:
      return false;
  }
}

std::string Describe(HRESULT result) {
  char number[16];
  std::snprintf(number, sizeof number, "0x%08lX",
                static_cast<unsigned long>(result));
  std::string text = number;
  wchar_t* message = nullptr;
  const DWORD length = FormatMessageW(
      FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM |
          FORMAT_MESSAGE_IGNORE_INSERTS,
      nullptr, static_cast<DWORD>(result),
      MAKELANGID(LANG_ENGLISH, SUBLANG_ENGLISH_US),
      reinterpret_cast<wchar_t*>(&message), 0, nullptr);
  if (length == 0) {
    // Media Foundation's own, in the language of the system.
    const HMODULE module = GetModuleHandleW(L"mfplat.dll");
    if (module != nullptr) {
      FormatMessageW(FORMAT_MESSAGE_ALLOCATE_BUFFER |
                         FORMAT_MESSAGE_FROM_HMODULE |
                         FORMAT_MESSAGE_IGNORE_INSERTS,
                     module, static_cast<DWORD>(result), 0,
                     reinterpret_cast<wchar_t*>(&message), 0, nullptr);
    }
  }
  if (message != nullptr) {
    std::wstring described = message;
    LocalFree(message);
    while (!described.empty() &&
           (described.back() == L'\n' || described.back() == L'\r' ||
            described.back() == L' ' || described.back() == L'.')) {
      described.pop_back();
    }
    if (!described.empty()) text += ", " + Utf8(described);
  }
  return text;
}

std::string Utf8(const std::wstring& text) {
  if (text.empty()) return {};
  const int size = WideCharToMultiByte(CP_UTF8, 0, text.data(),
                                       static_cast<int>(text.size()), nullptr,
                                       0, nullptr, nullptr);
  std::string result(static_cast<size_t>(size), '\0');
  WideCharToMultiByte(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                      result.data(), size, nullptr, nullptr);
  return result;
}

std::wstring Wide(const std::string& text) {
  if (text.empty()) return {};
  const int size = MultiByteToWideChar(
      CP_UTF8, 0, text.data(), static_cast<int>(text.size()), nullptr, 0);
  std::wstring result(static_cast<size_t>(size), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                      result.data(), size);
  return result;
}

}  // namespace zx_camera
