#ifndef ZX_CAMERA_CAMERA_ERROR_H_
#define ZX_CAMERA_CAMERA_ERROR_H_

#include <windows.h>

#include <string>

#include "messages.g.h"

namespace zx_camera {

/// An error with a code that Dart knows.
struct CameraError {
  ErrorMessage code;
  std::string message;

  /// Of a call of the system that failed: what was being done, and the result.
  static CameraError Of(HRESULT result, const std::string& doing);

  /// As Dart receives it.
  FlutterError ToPigeon() const;
};

/// Whether the system refuses the camera because another app has it.
bool IsInUse(HRESULT result);

/// "0x80070005, access is denied", in English where the system has it.
std::string Describe(HRESULT result);

std::string Utf8(const std::wstring& text);
std::wstring Wide(const std::string& text);

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_ERROR_H_
