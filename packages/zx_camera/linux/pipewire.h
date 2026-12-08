#ifndef ZX_CAMERA_PIPEWIRE_H_
#define ZX_CAMERA_PIPEWIRE_H_

#include <functional>
#include <memory>
#include <string>
#include <vector>

#include "devices.h"
#include "output.h"

namespace zx_camera {

/// A connection to PipeWire, and the cameras it has: nodes of video sources
/// in the role of a camera. May be called from any thread. A plugin built
/// without the headers of PipeWire has none.
class PipeWire {
 public:
  /// Which cameras: all, as the portal gives them, or those that only
  /// libcamera drives, which V4L2 has none of.
  enum class Which { kAll, kLibcamera };

  /// Whether the plugin was built with PipeWire, and libpipewire is there.
  static bool IsAvailable();

  /// Connects through `fd`, of the portal, or to the daemon if it is -1, and
  /// takes `fd`. `on_change` is called on PipeWire's thread when the cameras
  /// change or the connection breaks. Null if there is no PipeWire.
  static std::shared_ptr<PipeWire> Connect(int fd, Which which,
                                           std::function<void()> on_change);

  virtual ~PipeWire() = default;

  /// The cameras, the default one first: waits a little for those that just
  /// came to tell their formats.
  virtual std::vector<Device> Cameras() = 0;

  /// False once the connection broke: the daemon went, or the portal took
  /// the camera away.
  virtual bool IsConnected() = 0;
};

/// The output of a camera of `pipewire`.
std::unique_ptr<Output> NewPipeWireOutput(
    std::shared_ptr<PipeWire> pipewire, const Core* core, zxc_session* session,
    std::shared_ptr<PreviewTexture> texture, bool mirrored,
    Output::Listener listener);

}  // namespace zx_camera

#endif  // ZX_CAMERA_PIPEWIRE_H_
