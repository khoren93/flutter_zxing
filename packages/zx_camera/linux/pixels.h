#ifndef ZX_CAMERA_PIXELS_H_
#define ZX_CAMERA_PIXELS_H_

#include <cstddef>
#include <cstdint>
#include <optional>

#include "zxc_processor.h"

namespace zx_camera {

/// The most planes of memory a frame of V4L2 is in: Y, U and V of YUV420M.
constexpr int kMaxBuffers = 3;

/// How the frames of a camera lie in its buffers: what VIDIOC_S_FMT says.
struct Layout {
  uint32_t pixel_format = 0;
  int32_t width = 0;
  int32_t height = 0;
  /// Bytes from a row to the next of each plane of memory. Of a format in one
  /// buffer only the first: the strides of its other planes follow from it.
  int32_t strides[kMaxBuffers] = {0, 0, 0};
  int32_t matrix = ZXC_MATRIX_BT601;
  bool full_range = false;
};

/// The filled bytes of a plane of memory of a frame.
struct Bytes {
  const uint8_t* data = nullptr;
  size_t used = 0;
};

/// Whether a node of V4L2 with these capabilities (its device_caps) is a
/// camera: one that captures video and streams it, in one plane of memory or
/// in several. Not those of metadata, codecs, nor those of the media
/// controller (V4L2_CAP_IO_MC), whose input is set up in the graph of the
/// media device: those of sensors that libcamera drives.
bool IsCameraNode(uint32_t caps);

/// Whether the plugin reads frames of a pixel format of V4L2, and how much work
/// it is, as in ModeCandidate: 0 for those the core reads as they are, 1 for a
/// copy, 2 for JPEG.
std::optional<int> WorkOf(uint32_t pixel_format);

/// Bytes of a row of the first plane of a format, where the driver does not
/// tell.
int32_t DefaultStride(uint32_t pixel_format, int32_t width);

/// The matrix and range of YUV frames, from what VIDIOC_S_FMT says of their
/// colors: values of V4L2, the defaults of the colorspace where it says none.
void ReadColors(uint32_t colorspace, uint32_t ycbcr_enc, uint32_t quantization,
                Layout* layout);

/// The bytes a frame of `layout` needs in a copy the core reads: 0 for one it
/// reads as it is.
size_t CopySize(const Layout& layout);

/// A frame of `layout`, in `count` planes of memory, as the core gets it in
/// `frame`: described as it is, or copied into `copy` of CopySize. False if
/// the bytes are too few or broken, or not those of the format.
bool ReadFrame(const Layout& layout, const Bytes* bytes, int count,
               uint8_t* copy, zxc_frame* frame);

/// The planes of a YUV frame of `layout` that the core reads as it is, in the
/// frame: format, size and planes. Of 4:2:2, the colors of every other row.
/// False if the bytes are too few for a frame, or the format is not one of
/// those.
bool DescribeFrame(const Layout& layout, const Bytes* bytes, int count,
                   zxc_frame* frame);

/// The bytes of an NV12 frame of this size in one block, rows without gaps.
size_t Nv12Size(int32_t width, int32_t height);

/// Packed 4:2:2 (YUYV, YVYU, UYVY, VYUY) to NV12 in `out`, of Nv12Size;
/// `frame` describes it. U and V of a pair of rows are those of the first of
/// them. False if the bytes are too few.
bool PackedYuvToNv12(const Layout& layout, const uint8_t* data, size_t used,
                     uint8_t* out, zxc_frame* frame);

/// The bytes of an RGBA frame of this size, rows without gaps.
size_t RgbaSize(int32_t width, int32_t height);

/// RGB of 16, 24 or 32 bits in any order to RGBA in `out`, of RgbaSize, its
/// alpha opaque: that of cameras means nothing. False if the bytes are too
/// few.
bool RgbToRgba(const Layout& layout, const uint8_t* data, size_t used,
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
