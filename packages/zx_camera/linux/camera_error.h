#ifndef ZX_CAMERA_CAMERA_ERROR_H_
#define ZX_CAMERA_CAMERA_ERROR_H_

#include <string>

#include "messages.g.h"

namespace zx_camera {

/// An error with a code that Dart knows.
struct CameraError {
  ZxCameraErrorMessage code;
  std::string message;

  /// Of a call of the system that failed with `error` (errno): what was being
  /// done, and why.
  static CameraError Of(int error, const std::string& doing);

  /// The name Dart knows the code by.
  const char* CodeName() const;
};

/// Whether the system refuses the camera because another app has it.
bool IsInUse(int error);

/// Whether the camera is gone.
bool IsGone(int error);

}  // namespace zx_camera

#endif  // ZX_CAMERA_CAMERA_ERROR_H_
