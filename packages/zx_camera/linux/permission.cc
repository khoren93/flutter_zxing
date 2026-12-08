#include "permission.h"

#include <dirent.h>
#include <unistd.h>

#include <cstring>

namespace zx_camera {
namespace permission {

ZxCameraPermissionMessage Check() {
  std::vector<std::string> paths;
  if (DIR* dir = opendir("/sys/class/video4linux")) {
    while (const dirent* entry = readdir(dir)) {
      if (std::strncmp(entry->d_name, "video", 5) == 0) {
        paths.push_back(std::string("/dev/") + entry->d_name);
      }
    }
    closedir(dir);
  }
  return CheckNodes(paths);
}

ZxCameraPermissionMessage CheckNodes(const std::vector<std::string>& paths) {
  bool any = false;
  for (const std::string& path : paths) {
    if (access(path.c_str(), F_OK) != 0) continue;
    any = true;
    if (access(path.c_str(), R_OK | W_OK) == 0) {
      return ZX_CAMERA_PERMISSION_MESSAGE_GRANTED;
    }
  }
  // Without cameras nothing is refused.
  return any ? ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED
             : ZX_CAMERA_PERMISSION_MESSAGE_GRANTED;
}

}  // namespace permission
}  // namespace zx_camera
