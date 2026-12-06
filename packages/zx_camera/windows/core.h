#ifndef ZX_CAMERA_CORE_H_
#define ZX_CAMERA_CORE_H_

#include <cstdint>

#include "zxc_processor.h"

extern "C" {
typedef struct zxc_session zxc_session;
}

namespace zx_camera {

/// The functions of the core for a platform, those of src/zxc.h, in zxc.dll.
/// The plugin is built apart from the core and does not link it: it takes
/// them from the library that Dart has loaded.
class Core {
 public:
  /// Null if Dart has not loaded the core.
  static const Core* Find();

  void Start(zxc_session* session, int32_t max_frames) const {
    start_(session, max_frames);
  }
  void Stop(zxc_session* session) const { stop_(session); }
  void End(zxc_session* session) const { end_(session); }

  /// False if the camera of the session has been disposed of.
  bool Submit(zxc_session* session, const zxc_frame* frame,
              void (*release)(void* buffer), void* buffer) const {
    return submit_(session, frame, release, buffer);
  }

  bool IsDisposed(zxc_session* session) const { return is_disposed_(session); }

 private:
  Core() = default;

  void (*start_)(zxc_session*, int32_t) = nullptr;
  void (*stop_)(zxc_session*) = nullptr;
  void (*end_)(zxc_session*) = nullptr;
  bool (*submit_)(zxc_session*, const zxc_frame*, void (*)(void*),
                  void*) = nullptr;
  bool (*is_disposed_)(zxc_session*) = nullptr;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CORE_H_
