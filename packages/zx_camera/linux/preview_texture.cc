#include "preview_texture.h"

#include <mutex>
#include <utility>

namespace zx_camera {

/// The frames of RGBA, which the engine reads on its raster thread: the one it
/// draws stays until the next one is drawn.
class PreviewPixels {
 public:
  explicit PreviewPixels(const Core* core) : core_(core) {}
  ~PreviewPixels() {
    core_->Free(ready_.data);
    core_->Free(shown_.data);
  }

  PreviewPixels(const PreviewPixels&) = delete;
  PreviewPixels& operator=(const PreviewPixels&) = delete;

  const Core* core() const { return core_; }

  /// Takes a frame made by the core; one that was not drawn is dropped.
  void Put(uint8_t* data, uint32_t width, uint32_t height) {
    Picture old;
    {
      std::lock_guard<std::mutex> guard(lock_);
      old = std::exchange(ready_, Picture{data, width, height});
    }
    core_->Free(old.data);
  }

  /// For the engine: the newest frame.
  void Take(const uint8_t** buffer, uint32_t* width, uint32_t* height) {
    Picture old;
    std::lock_guard<std::mutex> guard(lock_);
    if (ready_.data != nullptr) {
      old = std::exchange(shown_, std::exchange(ready_, Picture{}));
    }
    if (shown_.data != nullptr) {
      *buffer = shown_.data;
      *width = shown_.width;
      *height = shown_.height;
    } else {
      // Before the first frame: a pixel of nothing.
      static const uint8_t kNothing[4] = {0, 0, 0, 0};
      *buffer = kNothing;
      *width = 1;
      *height = 1;
    }
    // Not drawn any more: the engine copied it when it took the one before.
    core_->Free(old.data);
  }

 private:
  struct Picture {
    uint8_t* data = nullptr;
    uint32_t width = 0;
    uint32_t height = 0;
  };

  const Core* const core_;
  std::mutex lock_;
  Picture ready_;
  Picture shown_;
};

}  // namespace zx_camera

G_DECLARE_FINAL_TYPE(ZxCameraPreview, zx_camera_preview, ZX_CAMERA, PREVIEW,
                     FlPixelBufferTexture)

struct _ZxCameraPreview {
  FlPixelBufferTexture parent_instance;
  std::shared_ptr<zx_camera::PreviewPixels>* pixels;
};

G_DEFINE_TYPE(ZxCameraPreview, zx_camera_preview,
              fl_pixel_buffer_texture_get_type())

static gboolean zx_camera_preview_copy_pixels(FlPixelBufferTexture* texture,
                                              const uint8_t** buffer,
                                              uint32_t* width, uint32_t* height,
                                              GError**) {
  ZxCameraPreview* self = ZX_CAMERA_PREVIEW(texture);
  (*self->pixels)->Take(buffer, width, height);
  return TRUE;
}

static void zx_camera_preview_finalize(GObject* object) {
  delete ZX_CAMERA_PREVIEW(object)->pixels;
  G_OBJECT_CLASS(zx_camera_preview_parent_class)->finalize(object);
}

static void zx_camera_preview_class_init(ZxCameraPreviewClass* klass) {
  FL_PIXEL_BUFFER_TEXTURE_CLASS(klass)->copy_pixels =
      zx_camera_preview_copy_pixels;
  G_OBJECT_CLASS(klass)->finalize = zx_camera_preview_finalize;
}

static void zx_camera_preview_init(ZxCameraPreview* self) {
  self->pixels = new std::shared_ptr<zx_camera::PreviewPixels>();
}

namespace zx_camera {

std::shared_ptr<PreviewTexture> PreviewTexture::Create(
    FlTextureRegistrar* registrar, const Core* core,
    std::shared_ptr<MainThread> main_thread) {
  std::shared_ptr<PreviewTexture> texture(new PreviewTexture());
  texture->pixels_ = std::make_shared<PreviewPixels>(core);
  ZxCameraPreview* preview =
      ZX_CAMERA_PREVIEW(g_object_new(zx_camera_preview_get_type(), nullptr));
  *preview->pixels = texture->pixels_;
  texture->texture_ = FL_TEXTURE(preview);
  texture->registrar_ = FL_TEXTURE_REGISTRAR(g_object_ref(registrar));
  texture->main_thread_ = std::move(main_thread);
  texture->converter_ = core->CreateConverter();
  if (texture->converter_ == nullptr ||
      !fl_texture_registrar_register_texture(registrar, texture->texture_)) {
    return nullptr;
  }
  texture->registered_ = true;
  texture->id_ = fl_texture_get_id(texture->texture_);
  return texture;
}

PreviewTexture::~PreviewTexture() {
  if (converter_ != nullptr) pixels_->core()->FreeConverter(converter_);
  // Let go of on the platform thread, as the engine does: that of its GL
  // context. Not at all if the engine is gone.
  main_thread_->Post([texture = texture_, registrar = registrar_] {
    g_object_unref(texture);
    g_object_unref(registrar);
  });
}

void PreviewTexture::Show(const zxc_frame& frame) {
  zxc_image_options options = {};
  options.format = ZXC_FORMAT_RGBA;
  options.right = 1;
  options.bottom = 1;
  zxc_result image = {};
  const Core* core = pixels_->core();
  if (!core->Convert(converter_, &frame, &options, &image)) return;
  if (image.row_stride != image.width * 4) {
    core->Free(image.data);
    return;
  }
  pixels_->Put(image.data, static_cast<uint32_t>(image.width),
               static_cast<uint32_t>(image.height));
  if (told_.exchange(true)) return;
  std::weak_ptr<PreviewTexture> weak = weak_from_this();
  main_thread_->Post([weak] {
    auto texture = weak.lock();
    if (!texture) return;
    texture->told_ = false;
    if (texture->registered_) {
      fl_texture_registrar_mark_texture_frame_available(texture->registrar_,
                                                        texture->texture_);
    }
  });
}

void PreviewTexture::Unregister() {
  // Kept alive until it is done.
  main_thread_->Post([texture = shared_from_this()] {
    if (!texture->registered_) return;
    texture->registered_ = false;
    fl_texture_registrar_unregister_texture(texture->registrar_,
                                            texture->texture_);
  });
}

}  // namespace zx_camera
