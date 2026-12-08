#include "pipewire_api.h"

#include <dlfcn.h>

#include <mutex>

namespace zx_camera {

const PipeWireApi* PipeWireApi::Get() {
  static PipeWireApi api;
  static const PipeWireApi* loaded = nullptr;
  static std::once_flag once;
  std::call_once(once, [] {
    // Kept for the life of the process, as PipeWire's own threads may be.
    void* library =
        dlopen("libpipewire-0.3.so.0", RTLD_NOW | RTLD_LOCAL | RTLD_NODELETE);
    if (library == nullptr) return;
#define ZX_CAMERA_LOAD(name)                                              \
  api.name = reinterpret_cast<decltype(api.name)>(dlsym(library, #name)); \
  if (api.name == nullptr) return;
    ZX_CAMERA_PIPEWIRE_FUNCTIONS(ZX_CAMERA_LOAD)
#undef ZX_CAMERA_LOAD
    api.pw_init(nullptr, nullptr);
    loaded = &api;
  });
  return loaded;
}

}  // namespace zx_camera
