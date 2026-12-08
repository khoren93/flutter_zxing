#ifndef ZX_CAMERA_CORE_H_
#define ZX_CAMERA_CORE_H_

#include <cstdint>

// Only its declarations: the core is not linked.
#include "zxc.h"

namespace zx_camera {

/// The functions of the core for a platform, those of src/zxc.h, in
/// libzxc.so. The plugin is built apart from the core and does not link it: it
/// takes them from the library that Dart has loaded.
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

  /// The conversion of frames, for the preview.
  zxc_converter* CreateConverter() const { return converter_create_(); }
  void FreeConverter(zxc_converter* converter) const {
    converter_free_(converter);
  }
  bool Convert(zxc_converter* converter, const zxc_frame* frame,
               const zxc_image_options* options, zxc_result* out) const {
    return convert_(converter, frame, options, out);
  }
  /// Of what Convert made.
  void Free(void* memory) const { free_(memory); }

 private:
  Core() = default;

  void (*start_)(zxc_session*, int32_t) = nullptr;
  void (*stop_)(zxc_session*) = nullptr;
  void (*end_)(zxc_session*) = nullptr;
  bool (*submit_)(zxc_session*, const zxc_frame*, void (*)(void*),
                  void*) = nullptr;
  bool (*is_disposed_)(zxc_session*) = nullptr;
  zxc_converter* (*converter_create_)() = nullptr;
  void (*converter_free_)(zxc_converter*) = nullptr;
  bool (*convert_)(zxc_converter*, const zxc_frame*, const zxc_image_options*,
                   zxc_result*) = nullptr;
  void (*free_)(void*) = nullptr;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_CORE_H_
