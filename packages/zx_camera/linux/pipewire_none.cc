// Of a plugin built without the headers of PipeWire: no cameras of it.
#include <unistd.h>

#include "pipewire.h"

namespace zx_camera {

bool PipeWire::IsAvailable() { return false; }

std::shared_ptr<PipeWire> PipeWire::Connect(int fd, Which,
                                            std::function<void()>) {
  if (fd >= 0) close(fd);
  return nullptr;
}

std::unique_ptr<Output> NewPipeWireOutput(std::shared_ptr<PipeWire>,
                                          const Core*, zxc_session*,
                                          std::shared_ptr<PreviewTexture>, bool,
                                          Output::Listener) {
  return nullptr;
}

}  // namespace zx_camera
