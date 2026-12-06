#ifndef ZX_CAMERA_PREVIEW_TEXTURE_H_
#define ZX_CAMERA_PREVIEW_TEXTURE_H_

#include <d3d11.h>
#include <flutter/texture_registrar.h>
#include <wrl/client.h>

#include <memory>
#include <mutex>
#include <string>

#include "nv12.h"

namespace zx_camera {

/// The last frame, for Flutter to draw. The graphics card turns it into BGRA,
/// in a texture that the engine opens by its shared handle: the processor
/// copies only the frame to the card.
class PreviewTexture : public std::enable_shared_from_this<PreviewTexture> {
 public:
  /// On the platform thread. Null, and why in `error`, if the graphics card
  /// cannot make one.
  static std::shared_ptr<PreviewTexture> Create(
      flutter::TextureRegistrar* registrar, IDXGIAdapter* adapter,
      std::string* error);

  PreviewTexture(const PreviewTexture&) = delete;
  PreviewTexture& operator=(const PreviewTexture&) = delete;

  int64_t id() const { return id_; }

  /// Draws a frame. On the thread of frames, one at a time.
  void Show(const Nv12& picture, int32_t matrix, bool full_range);

  /// Once, on any thread while the engine runs. It is let go of when the
  /// engine is done with it.
  void Unregister();

 private:
  PreviewTexture() = default;

  /// Textures of the size of the frames.
  bool Prepare(int32_t width, int32_t height);
  void SetColors(int32_t matrix, bool full_range);
  bool Upload(const Nv12& picture);

  /// On the raster thread.
  const FlutterDesktopGpuSurfaceDescriptor* Descriptor();
  static void ReleaseDescriptor(void* context);

  flutter::TextureRegistrar* registrar_ = nullptr;
  std::unique_ptr<flutter::TextureVariant> variant_;
  int64_t id_ = -1;

  Microsoft::WRL::ComPtr<ID3D11Device> device_;
  Microsoft::WRL::ComPtr<ID3D11DeviceContext> context_;
  Microsoft::WRL::ComPtr<ID3D11VideoDevice> video_device_;
  Microsoft::WRL::ComPtr<ID3D11VideoContext> video_context_;

  // Of the thread of frames.
  int32_t width_ = 0;
  int32_t height_ = 0;
  int32_t matrix_ = -1;
  bool full_range_ = false;
  bool broken_ = false;
  Microsoft::WRL::ComPtr<ID3D11Texture2D> staging_;
  Microsoft::WRL::ComPtr<ID3D11Texture2D> input_;
  Microsoft::WRL::ComPtr<ID3D11Texture2D> output_;
  Microsoft::WRL::ComPtr<ID3D11VideoProcessorEnumerator> enumerator_;
  Microsoft::WRL::ComPtr<ID3D11VideoProcessor> processor_;
  Microsoft::WRL::ComPtr<ID3D11VideoProcessorInputView> input_view_;
  Microsoft::WRL::ComPtr<ID3D11VideoProcessorOutputView> output_view_;
  HANDLE output_handle_ = nullptr;

  // What the engine draws: held while it reads it.
  std::mutex shown_lock_;
  HANDLE shown_handle_ = nullptr;
  int32_t shown_width_ = 0;
  int32_t shown_height_ = 0;
  FlutterDesktopGpuSurfaceDescriptor descriptor_ = {};
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_PREVIEW_TEXTURE_H_
