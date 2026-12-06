#ifndef ZX_CAMERA_PERMISSION_H_
#define ZX_CAMERA_PERMISSION_H_

#include "messages.g.h"

namespace zx_camera {

/// Whether the app may use the camera: what the privacy settings of Windows
/// say for apps that are not packaged. They do not ask the user; Windows
/// refuses the camera itself where they say no.
namespace permission {

PermissionMessage Check();

/// Opens the page of the camera in the privacy settings. On the platform
/// thread; false if it could not be opened.
bool OpenSettings();

}  // namespace permission

}  // namespace zx_camera

#endif  // ZX_CAMERA_PERMISSION_H_
