#ifndef ZX_CAMERA_NV12_H_
#define ZX_CAMERA_NV12_H_

#include <cstddef>
#include <cstdint>

#include "zxc_processor.h"

namespace zx_camera {

/// A picture in NV12: a plane of luma, then one of U and V interleaved, at
/// half the size. Its rows go from top to bottom of the picture, `stride`
/// bytes apart in memory, in both planes; a negative stride means that they
/// lie from the bottom up in memory, as Media Foundation may give them.
struct Nv12 {
  const uint8_t* luma = nullptr;    // The top row.
  const uint8_t* chroma = nullptr;  // The top row.
  int64_t stride = 0;
  int32_t width = 0;
  int32_t height = 0;

  /// Bytes of a row of chroma: U and V for every two pixels.
  int32_t ChromaRowBytes() const { return (width + 1) / 2 * 2; }
  int32_t ChromaRows() const { return (height + 1) / 2; }
};

/// The part (x, y, width, height) of a buffer locked as Media Foundation
/// locks it: `top` is the top row and `pitch` the step to the next one, with
/// `buffer_height` rows of luma, which those of chroma follow in the same
/// direction. x and y are even.
Nv12 LocateNv12(const uint8_t* top, int64_t pitch, int32_t buffer_height,
                int32_t x, int32_t y, int32_t width, int32_t height);

/// Whether all its pixels lie in the `length` bytes from `start`.
bool LiesWithin(const Nv12& picture, const uint8_t* start, size_t length);

/// The frame of it for the core, which wants rows from the top down in memory:
/// the stride is positive. Sets the format, the size and the planes.
void DescribeFrame(const Nv12& picture, zxc_frame* frame);

/// A copy whose rows lie from the top down in memory, in one block of
/// `std::malloc` that `*block` gets. False if out of memory.
bool CopyUpright(const Nv12& picture, uint8_t** block, Nv12* copy);

}  // namespace zx_camera

#endif  // ZX_CAMERA_NV12_H_
