#ifndef ZX_CAMERA_PIXELS_H_
#define ZX_CAMERA_PIXELS_H_

#include <cstddef>
#include <cstdint>

#include "zxc_processor.h"

namespace zx_camera {

/// How the frames of a camera lie in its buffers: what VIDIOC_S_FMT says.
struct Layout {
  uint32_t pixel_format = 0;
  int32_t width = 0;
  int32_t height = 0;
  /// Bytes from a row of the first plane to the next.
  int32_t stride = 0;
  /// The bytes of a whole frame, the most a buffer holds.
  size_t size = 0;
  int32_t matrix = ZXC_MATRIX_BT601;
  bool full_range = false;
};

/// The matrix and range of YUV frames, from what VIDIOC_S_FMT says of their
/// colors: values of V4L2, the defaults of the colorspace where it says none.
void ReadColors(uint32_t colorspace, uint32_t ycbcr_enc, uint32_t quantization,
                Layout* layout);

/// The planes of a frame of `layout` at `data`, `used` bytes of it filled, in
/// the frame: format, size and planes. False if the bytes are too few for a
/// frame, or the format is not one the core reads as it is.
bool DescribeFrame(const Layout& layout, const uint8_t* data, size_t used,
                   zxc_frame* frame);

/// The bytes of an NV12 frame of this size in one block, rows without gaps.
size_t Nv12Size(int32_t width, int32_t height);

/// YUYV (4:2:2, packed) to NV12 in `out`, of Nv12Size; `frame` describes it.
/// U and V of a pair of rows are those of the first of them. False if the
/// bytes are too few.
bool YuyvToNv12(const Layout& layout, const uint8_t* data, size_t used,
                uint8_t* out, zxc_frame* frame);

/// The bytes a decoded JPEG of this size needs: Y, U and V with room for whole
/// blocks of 16 rows.
size_t JpegSize(int32_t width, int32_t height);

/// A JPEG frame (MJPEG) decoded into `out`, of JpegSize, without turning its
/// colors into RGB: I420 for the core, whose U and V rows are every other one
/// of a JPEG with colors in every row (4:2:2). Full range, BT.601, as JPEG is.
/// False if it is not a JPEG of the size of `layout` in 4:2:0 or 4:2:2, or is
/// broken.
bool DecodeJpeg(const Layout& layout, const uint8_t* data, size_t used,
                uint8_t* out, zxc_frame* frame);

}  // namespace zx_camera

#endif  // ZX_CAMERA_PIXELS_H_
