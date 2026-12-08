#include "camera_error.h"

#include <cerrno>
#include <cstring>

namespace zx_camera {

namespace {

ZxCameraErrorMessage CodeOf(int error) {
  if (IsGone(error)) return ZX_CAMERA_ERROR_MESSAGE_DISCONNECTED;
  switch (error) {
    case EACCES:
    case EPERM:
      return ZX_CAMERA_ERROR_MESSAGE_PERMISSION_DENIED;
    case EINVAL:
    case ENOTTY:
      return ZX_CAMERA_ERROR_MESSAGE_UNSUPPORTED;
    default:
      return ZX_CAMERA_ERROR_MESSAGE_FAILED;
  }
}

}  // namespace

CameraError CameraError::Of(int error, const std::string& doing) {
  std::string message = doing + ": " + std::strerror(error) + ".";
  if (error == EACCES || error == EPERM) {
    message +=
        " The user may need to be in the group that owns the camera, often "
        "\"video\".";
  }
  return CameraError{CodeOf(error), message};
}

const char* CameraError::CodeName() const {
  switch (code) {
    case ZX_CAMERA_ERROR_MESSAGE_PERMISSION_DENIED:
      return "permissionDenied";
    case ZX_CAMERA_ERROR_MESSAGE_NOT_FOUND:
      return "notFound";
    case ZX_CAMERA_ERROR_MESSAGE_DISCONNECTED:
      return "disconnected";
    case ZX_CAMERA_ERROR_MESSAGE_UNSUPPORTED:
      return "unsupported";
    case ZX_CAMERA_ERROR_MESSAGE_FAILED:
      break;
  }
  return "failed";
}

bool IsInUse(int error) { return error == EBUSY; }

bool IsGone(int error) {
  return error == ENODEV || error == ENXIO || error == ENOENT;
}

}  // namespace zx_camera
