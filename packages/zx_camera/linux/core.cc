#include "core.h"

#include <dlfcn.h>
#include <link.h>

#include <cstring>
#include <mutex>
#include <string>

namespace zx_camera {

namespace {

template <typename T>
bool Resolve(void* library, const char* name, T* function) {
  *function = reinterpret_cast<T>(dlsym(library, name));
  return *function != nullptr;
}

/// The path of the loaded library whose file is libzxc.so: Dart loads it by
/// its full path, which differs from app to app.
int FindPath(struct dl_phdr_info* info, size_t, void* data) {
  const char* path = info->dlpi_name;
  if (path == nullptr) return 0;
  const char* slash = std::strrchr(path, '/');
  const char* file = slash != nullptr ? slash + 1 : path;
  if (std::strcmp(file, "libzxc.so") != 0) return 0;
  *static_cast<std::string*>(data) = path;
  return 1;
}

}  // namespace

const Core* Core::Find() {
  static std::mutex lock;
  static Core* found = nullptr;
  std::lock_guard<std::mutex> guard(lock);
  if (found != nullptr) return found;
  std::string path;
  dl_iterate_phdr(FindPath, &path);
  if (path.empty()) return nullptr;
  // Not loaded again, and kept loaded from here on: frames on their way call
  // into it.
  void* library = dlopen(path.c_str(), RTLD_NOW | RTLD_NOLOAD);
  if (library == nullptr) return nullptr;
  static Core core;
  if (!Resolve(library, "zxc_session_start", &core.start_) ||
      !Resolve(library, "zxc_session_stop", &core.stop_) ||
      !Resolve(library, "zxc_session_end", &core.end_) ||
      !Resolve(library, "zxc_session_submit", &core.submit_) ||
      !Resolve(library, "zxc_session_is_disposed", &core.is_disposed_) ||
      !Resolve(library, "zxc_converter_create", &core.converter_create_) ||
      !Resolve(library, "zxc_converter_free", &core.converter_free_) ||
      !Resolve(library, "zxc_convert", &core.convert_) ||
      !Resolve(library, "zxc_free", &core.free_)) {
    dlclose(library);
    return nullptr;
  }
  found = &core;
  return found;
}

}  // namespace zx_camera
