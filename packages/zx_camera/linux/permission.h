#ifndef ZX_CAMERA_PERMISSION_H_
#define ZX_CAMERA_PERMISSION_H_

#include <string>
#include <vector>

#include "messages.g.h"

namespace zx_camera {

/// Whether the app may use the camera. Linux has no permission of apps, only
/// of users: the nodes of the cameras belong to a group, often "video", that
/// the user must be in. Nothing asks the user, but in the sandbox of Flatpak,
/// where the portal does.
namespace permission {

ZxCameraPermissionMessage Check();

/// Of the nodes in /dev given: blocked if there are some and the user may
/// open none of them.
ZxCameraPermissionMessage CheckNodes(const std::vector<std::string>& paths);

}  // namespace permission

}  // namespace zx_camera

#endif  // ZX_CAMERA_PERMISSION_H_
