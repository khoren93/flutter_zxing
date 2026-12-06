#include "nv12.h"

#include <algorithm>
#include <cstdlib>
#include <cstring>

namespace zx_camera {

namespace {

/// The lowest and the one past the highest address of a plane's pixels.
void Span(const uint8_t* top, int64_t stride, int32_t rows, int32_t row_bytes,
          const uint8_t** low, const uint8_t** high) {
  const uint8_t* bottom = top + (rows - 1) * stride;
  *low = std::min(top, bottom);
  *high = std::max(top, bottom) + row_bytes;
}

}  // namespace

Nv12 LocateNv12(const uint8_t* top, int64_t pitch, int32_t buffer_height,
                int32_t x, int32_t y, int32_t width, int32_t height) {
  Nv12 picture;
  picture.stride = pitch;
  picture.width = width;
  picture.height = height;
  picture.luma = top + y * pitch + x;
  picture.chroma = top + buffer_height * pitch + y / 2 * pitch + x;
  return picture;
}

bool LiesWithin(const Nv12& picture, const uint8_t* start, size_t length) {
  if (picture.width < 1 || picture.height < 1 ||
      std::llabs(picture.stride) < picture.ChromaRowBytes()) {
    return false;
  }
  const uint8_t* end = start + length;
  const uint8_t* low;
  const uint8_t* high;
  Span(picture.luma, picture.stride, picture.height, picture.width, &low,
       &high);
  if (low < start || high > end) return false;
  Span(picture.chroma, picture.stride, picture.ChromaRows(),
       picture.ChromaRowBytes(), &low, &high);
  return low >= start && high <= end;
}

void DescribeFrame(const Nv12& picture, zxc_frame* frame) {
  frame->format = ZXC_FORMAT_NV12;
  frame->width = picture.width;
  frame->height = picture.height;
  frame->plane_count = 3;
  zxc_plane& y = frame->planes[0];
  y.data = picture.luma;
  y.width = picture.width;
  y.height = picture.height;
  y.row_stride = static_cast<int32_t>(picture.stride);
  y.pixel_stride = 1;
  zxc_plane& u = frame->planes[1];
  u.data = picture.chroma;
  u.width = (picture.width + 1) / 2;
  u.height = picture.ChromaRows();
  u.row_stride = static_cast<int32_t>(picture.stride);
  u.pixel_stride = 2;
  frame->planes[2] = u;
  frame->planes[2].data = picture.chroma + 1;
}

bool CopyUpright(const Nv12& picture, uint8_t** block, Nv12* copy) {
  const int32_t stride = picture.ChromaRowBytes();
  const size_t luma_size = static_cast<size_t>(stride) * picture.height;
  const size_t size =
      luma_size + static_cast<size_t>(stride) * picture.ChromaRows();
  auto* pixels = static_cast<uint8_t*>(std::malloc(size));
  if (pixels == nullptr) return false;
  for (int32_t row = 0; row < picture.height; row++) {
    std::memcpy(pixels + static_cast<size_t>(row) * stride,
                picture.luma + row * picture.stride, picture.width);
  }
  for (int32_t row = 0; row < picture.ChromaRows(); row++) {
    std::memcpy(pixels + luma_size + static_cast<size_t>(row) * stride,
                picture.chroma + row * picture.stride, stride);
  }
  *block = pixels;
  copy->luma = pixels;
  copy->chroma = pixels + luma_size;
  copy->stride = stride;
  copy->width = picture.width;
  copy->height = picture.height;
  return true;
}

}  // namespace zx_camera
