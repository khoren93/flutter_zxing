#ifndef ZX_CAMERA_PORTAL_H_
#define ZX_CAMERA_PORTAL_H_

#include <functional>

#include "messages.g.h"

namespace zx_camera {

/// The camera portal of the desktop, org.freedesktop.portal.Camera: how an app
/// in a sandbox of Flatpak has cameras, through PipeWire, once the user lets
/// it.
namespace portal {

/// Whether the cameras come through the portal: in a sandbox of Flatpak whose
/// desktop has the portal. ZX_CAMERA_PORTAL=1 makes it so outside one, to
/// try it.
bool IsUsed();

/// A connection to PipeWire with the cameras the app may have, which the
/// caller then has: -1 if the user has not let it have them.
int OpenPipeWire();

/// Asks the user, unless the desktop already knows the answer. On the
/// platform thread, which `done` is called on.
void Request(std::function<void(ZxCameraPermissionMessage)> done);

/// What the answer of the portal means: 0 is yes. Any other is no, and no
/// for good: the portal keeps the first answer of the user, as well as that
/// of a dialog they closed, and answers with it, without asking again, until
/// it is changed in the settings of privacy (xdg-desktop-portal 1.21).
inline ZxCameraPermissionMessage PermissionOf(uint32_t response) {
  return response == 0 ? ZX_CAMERA_PERMISSION_MESSAGE_GRANTED
                       : ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED;
}

}  // namespace portal

}  // namespace zx_camera

#endif  // ZX_CAMERA_PORTAL_H_
