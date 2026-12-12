#include "preview_texture.h"

#include <d3d10.h>

#include <cstring>

#include "camera_error.h"
#include "zxc_processor.h"

using Microsoft::WRL::ComPtr;

namespace zx_camera {

std::shared_ptr<PreviewTexture> PreviewTexture::Create(
    flutter::TextureRegistrar* registrar, IDXGIAdapter* adapter,
    std::string* error) {
  std::shared_ptr<PreviewTexture> texture(new PreviewTexture());
  texture->registrar_ = registrar;
  // On the card the engine draws with, which opens the shared texture.
  const D3D_FEATURE_LEVEL levels[] = {
      D3D_FEATURE_LEVEL_11_1, D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_1,
      D3D_FEATURE_LEVEL_10_0};
  HRESULT result = D3D11CreateDevice(
      adapter,
      adapter != nullptr ? D3D_DRIVER_TYPE_UNKNOWN : D3D_DRIVER_TYPE_HARDWARE,
      nullptr,
      D3D11_CREATE_DEVICE_VIDEO_SUPPORT | D3D11_CREATE_DEVICE_BGRA_SUPPORT,
      levels, ARRAYSIZE(levels), D3D11_SDK_VERSION, &texture->device_, nullptr,
      &texture->context_);
  if (SUCCEEDED(result)) result = texture->device_.As(&texture->video_device_);
  if (SUCCEEDED(result))
    result = texture->context_.As(&texture->video_context_);
  if (FAILED(result)) {
    *error =
        "The graphics card cannot show the camera: " + Describe(result) + ".";
    return nullptr;
  }
  // The context is the thread of frames' only, but the device is shared with
  // the threads that release what it made.
  ComPtr<ID3D10Multithread> multithread;
  if (SUCCEEDED(texture->context_.As(&multithread))) {
    multithread->SetMultithreadProtected(TRUE);
  }
  PreviewTexture* raw = texture.get();
  texture->variant_ =
      std::make_unique<flutter::TextureVariant>(flutter::GpuSurfaceTexture(
          kFlutterDesktopGpuSurfaceTypeDxgiSharedHandle,
          [raw](size_t, size_t) { return raw->Descriptor(); }));
  texture->id_ = registrar->RegisterTexture(texture->variant_.get());
  return texture;
}

void PreviewTexture::Unregister() {
  // The engine may draw it until then.
  registrar_->UnregisterTexture(id_, [self = shared_from_this()] {});
}

void PreviewTexture::Show(const Nv12& picture, int32_t matrix,
                          bool full_range) {
  if (broken_ || !Prepare(picture.width, picture.height)) return;
  SetColors(matrix, full_range);
  if (!Upload(picture)) return;
  context_->CopyResource(input_.Get(), staging_.Get());
  D3D11_VIDEO_PROCESSOR_STREAM stream = {};
  stream.Enable = TRUE;
  stream.pInputSurface = input_view_.Get();
  const HRESULT result = video_context_->VideoProcessorBlt(
      processor_.Get(), output_view_.Get(), 0, 1, &stream);
  if (FAILED(result)) {
    broken_ = true;
    return;
  }
  // Sent to the card before the engine is told, which draws with a device of
  // its own.
  context_->Flush();
  {
    std::lock_guard<std::mutex> guard(shown_lock_);
    shown_handle_ = output_handle_;
    shown_width_ = width_;
    shown_height_ = height_;
  }
  registrar_->MarkTextureFrameAvailable(id_);
}

bool PreviewTexture::Prepare(int32_t width, int32_t height) {
  // Of the even sides it keeps, or an odd one rebuilds it with every frame.
  if (width_ > 0 && (width & ~1) == width_ && (height & ~1) == height_) {
    return true;
  }
  {
    // The engine is not given the texture that is about to go.
    std::lock_guard<std::mutex> guard(shown_lock_);
    shown_handle_ = nullptr;
  }
  input_view_.Reset();
  output_view_.Reset();
  processor_.Reset();
  enumerator_.Reset();
  staging_.Reset();
  input_.Reset();
  output_.Reset();
  output_handle_ = nullptr;
  matrix_ = -1;
  width_ = height_ = 0;
  // NV12 has sides of even pixels: an odd last row or column is left out.
  const UINT even_width = static_cast<UINT>(width) & ~1u;
  const UINT even_height = static_cast<UINT>(height) & ~1u;
  if (even_width == 0 || even_height == 0) return false;

  D3D11_TEXTURE2D_DESC description = {};
  description.Width = even_width;
  description.Height = even_height;
  description.MipLevels = 1;
  description.ArraySize = 1;
  description.Format = DXGI_FORMAT_NV12;
  description.SampleDesc.Count = 1;
  description.Usage = D3D11_USAGE_STAGING;
  description.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
  HRESULT result = device_->CreateTexture2D(&description, nullptr, &staging_);
  if (SUCCEEDED(result)) {
    description.Usage = D3D11_USAGE_DEFAULT;
    description.CPUAccessFlags = 0;
    result = device_->CreateTexture2D(&description, nullptr, &input_);
  }
  if (SUCCEEDED(result)) {
    description.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
    description.BindFlags =
        D3D11_BIND_RENDER_TARGET | D3D11_BIND_SHADER_RESOURCE;
    description.MiscFlags = D3D11_RESOURCE_MISC_SHARED;
    result = device_->CreateTexture2D(&description, nullptr, &output_);
  }
  ComPtr<IDXGIResource> shared;
  if (SUCCEEDED(result)) result = output_.As(&shared);
  if (SUCCEEDED(result)) result = shared->GetSharedHandle(&output_handle_);

  D3D11_VIDEO_PROCESSOR_CONTENT_DESC content = {};
  content.InputFrameFormat = D3D11_VIDEO_FRAME_FORMAT_PROGRESSIVE;
  content.InputFrameRate = {30, 1};
  content.InputWidth = even_width;
  content.InputHeight = even_height;
  content.OutputFrameRate = {30, 1};
  content.OutputWidth = even_width;
  content.OutputHeight = even_height;
  content.Usage = D3D11_VIDEO_USAGE_PLAYBACK_NORMAL;
  if (SUCCEEDED(result)) {
    result =
        video_device_->CreateVideoProcessorEnumerator(&content, &enumerator_);
  }
  if (SUCCEEDED(result)) {
    result =
        video_device_->CreateVideoProcessor(enumerator_.Get(), 0, &processor_);
  }
  if (SUCCEEDED(result)) {
    D3D11_VIDEO_PROCESSOR_INPUT_VIEW_DESC view = {};
    view.ViewDimension = D3D11_VPIV_DIMENSION_TEXTURE2D;
    result = video_device_->CreateVideoProcessorInputView(
        input_.Get(), enumerator_.Get(), &view, &input_view_);
  }
  if (SUCCEEDED(result)) {
    D3D11_VIDEO_PROCESSOR_OUTPUT_VIEW_DESC view = {};
    view.ViewDimension = D3D11_VPOV_DIMENSION_TEXTURE2D;
    result = video_device_->CreateVideoProcessorOutputView(
        output_.Get(), enumerator_.Get(), &view, &output_view_);
  }
  if (FAILED(result)) {
    broken_ = true;
    OutputDebugStringA(
        ("zx_camera: the preview cannot be made: " + Describe(result) + ".\n")
            .c_str());
    return false;
  }
  video_context_->VideoProcessorSetStreamFrameFormat(
      processor_.Get(), 0, D3D11_VIDEO_FRAME_FORMAT_PROGRESSIVE);
  video_context_->VideoProcessorSetStreamAutoProcessingMode(processor_.Get(), 0,
                                                            FALSE);
  D3D11_VIDEO_PROCESSOR_COLOR_SPACE output = {};
  output.RGB_Range = 0;  // 0 to 255.
  video_context_->VideoProcessorSetOutputColorSpace(processor_.Get(), &output);
  width_ = static_cast<int32_t>(even_width);
  height_ = static_cast<int32_t>(even_height);
  return true;
}

void PreviewTexture::SetColors(int32_t matrix, bool full_range) {
  if (matrix == matrix_ && full_range == full_range_) return;
  matrix_ = matrix;
  full_range_ = full_range;
  D3D11_VIDEO_PROCESSOR_COLOR_SPACE input = {};
  input.YCbCr_Matrix = matrix == ZXC_MATRIX_BT601 ? 0 : 1;
  input.Nominal_Range = full_range ? D3D11_VIDEO_PROCESSOR_NOMINAL_RANGE_0_255
                                   : D3D11_VIDEO_PROCESSOR_NOMINAL_RANGE_16_235;
  video_context_->VideoProcessorSetStreamColorSpace(processor_.Get(), 0,
                                                    &input);
}

bool PreviewTexture::Upload(const Nv12& picture) {
  D3D11_MAPPED_SUBRESOURCE mapped = {};
  if (FAILED(context_->Map(staging_.Get(), 0, D3D11_MAP_WRITE, 0, &mapped))) {
    return false;
  }
  auto* luma = static_cast<uint8_t*>(mapped.pData);
  // The rows of chroma follow those of luma.
  uint8_t* chroma = luma + static_cast<size_t>(mapped.RowPitch) * height_;
  // Row by row: also those that lie from the bottom up.
  for (int32_t row = 0; row < height_; row++) {
    std::memcpy(luma + static_cast<size_t>(row) * mapped.RowPitch,
                picture.luma + row * picture.stride, width_);
  }
  for (int32_t row = 0; row < height_ / 2; row++) {
    std::memcpy(chroma + static_cast<size_t>(row) * mapped.RowPitch,
                picture.chroma + row * picture.stride, width_);
  }
  context_->Unmap(staging_.Get(), 0);
  return true;
}

const FlutterDesktopGpuSurfaceDescriptor* PreviewTexture::Descriptor() {
  // Held until the engine has read it: see ReleaseDescriptor.
  shown_lock_.lock();
  if (shown_handle_ == nullptr) {
    shown_lock_.unlock();
    return nullptr;
  }
  descriptor_.struct_size = sizeof descriptor_;
  descriptor_.handle = shown_handle_;
  descriptor_.width = descriptor_.visible_width = shown_width_;
  descriptor_.height = descriptor_.visible_height = shown_height_;
  descriptor_.format = kFlutterDesktopPixelFormatBGRA8888;
  descriptor_.release_callback = ReleaseDescriptor;
  descriptor_.release_context = this;
  return &descriptor_;
}

void PreviewTexture::ReleaseDescriptor(void* context) {
  static_cast<PreviewTexture*>(context)->shown_lock_.unlock();
}

}  // namespace zx_camera
