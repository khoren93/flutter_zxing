#ifndef ZX_CAMERA_PREVIEW_TEXTURE_H_
#define ZX_CAMERA_PREVIEW_TEXTURE_H_

#include <flutter_linux/flutter_linux.h>

#include <atomic>
#include <memory>

#include "core.h"
#include "threads.h"

namespace zx_camera {

class PreviewPixels;

/// The last frame, for Flutter to draw: the core turns it into RGBA, which the
/// engine copies to the graphics card.
class PreviewTexture : public std::enable_shared_from_this<PreviewTexture> {
 public:
  /// On the platform thread. Null if the engine does not take it.
  static std::shared_ptr<PreviewTexture> Create(
      FlTextureRegistrar* registrar, const Core* core,
      std::shared_ptr<MainThread> main_thread);

  ~PreviewTexture();

  PreviewTexture(const PreviewTexture&) = delete;
  PreviewTexture& operator=(const PreviewTexture&) = delete;

  int64_t id() const { return id_; }

  /// Draws a frame. On the thread of frames, one at a time.
  void Show(const zxc_frame& frame);

  /// Once, on any thread. The engine lets go of it on the platform thread.
  void Unregister();

 private:
  PreviewTexture() = default;

  FlTextureRegistrar* registrar_ = nullptr;
  FlTexture* texture_ = nullptr;
  std::shared_ptr<PreviewPixels> pixels_;
  std::shared_ptr<MainThread> main_thread_;
  int64_t id_ = -1;

  // Of the thread of frames.
  zxc_converter* converter_ = nullptr;

  /// Whether the engine has been told of a frame that it has not drawn yet.
  std::atomic<bool> told_{false};
  /// Of the platform thread.
  bool registered_ = false;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_PREVIEW_TEXTURE_H_
