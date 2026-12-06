#include "core.h"

#include <windows.h>

#include <mutex>

namespace zx_camera {

namespace {

template <typename T>
bool Resolve(HMODULE library, const char* name, T* function) {
  *function = reinterpret_cast<T>(
      reinterpret_cast<void*>(GetProcAddress(library, name)));
  return *function != nullptr;
}

}  // namespace

const Core* Core::Find() {
  static std::mutex lock;
  static Core* found = nullptr;
  std::lock_guard<std::mutex> guard(lock);
  if (found != nullptr) return found;
  // Kept loaded from here on: frames on their way call into it.
  HMODULE library = nullptr;
  if (!GetModuleHandleExW(0, L"zxc.dll", &library)) return nullptr;
  static Core core;
  if (!Resolve(library, "zxc_session_start", &core.start_) ||
      !Resolve(library, "zxc_session_stop", &core.stop_) ||
      !Resolve(library, "zxc_session_end", &core.end_) ||
      !Resolve(library, "zxc_session_submit", &core.submit_) ||
      !Resolve(library, "zxc_session_is_disposed", &core.is_disposed_)) {
    FreeLibrary(library);
    return nullptr;
  }
  found = &core;
  return found;
}

}  // namespace zx_camera
