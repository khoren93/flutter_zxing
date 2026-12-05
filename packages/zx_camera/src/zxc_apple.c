/* Frames of Apple platforms. Their plugin cannot link the core, which is built
 * apart from it: Dart passes it the functions. */
#include "zxc.h"

#ifdef __APPLE__

#include <CoreVideo/CoreVideo.h>

static int32_t matrix_of(CVPixelBufferRef pixels) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  /* The one that replaces it needs iOS 15. */
  const CFTypeRef matrix =
      CVBufferGetAttachment(pixels, kCVImageBufferYCbCrMatrixKey, NULL);
#pragma clang diagnostic pop
  if (matrix == NULL) return ZXC_MATRIX_BT601;
  if (CFEqual(matrix, kCVImageBufferYCbCrMatrix_ITU_R_709_2)) {
    return ZXC_MATRIX_BT709;
  }
  if (CFEqual(matrix, kCVImageBufferYCbCrMatrix_ITU_R_2020)) {
    return ZXC_MATRIX_BT2020;
  }
  return ZXC_MATRIX_BT601;
}

static zxc_plane plane_of(CVPixelBufferRef pixels, size_t index) {
  zxc_plane plane;
  plane.data = CVPixelBufferGetBaseAddressOfPlane(pixels, index);
  plane.width = (int32_t)CVPixelBufferGetWidthOfPlane(pixels, index);
  plane.height = (int32_t)CVPixelBufferGetHeightOfPlane(pixels, index);
  plane.row_stride = (int32_t)CVPixelBufferGetBytesPerRowOfPlane(pixels, index);
  plane.pixel_stride = index == 0 ? 1 : 2;
  return plane;
}

/* Of a locked buffer. False if it is in a format that was not asked for. */
static bool describe(CVPixelBufferRef pixels, zxc_frame* frame) {
  const OSType type = CVPixelBufferGetPixelFormatType(pixels);
  frame->width = (int32_t)CVPixelBufferGetWidth(pixels);
  frame->height = (int32_t)CVPixelBufferGetHeight(pixels);
  frame->native_buffer = pixels;
  switch (type) {
    case kCVPixelFormatType_420YpCbCr8BiPlanarFullRange:
    case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange:
      frame->format = ZXC_FORMAT_NV12;
      frame->full_range = type == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange;
      frame->color_matrix = matrix_of(pixels);
      frame->plane_count = 3;
      frame->planes[0] = plane_of(pixels, 0);
      frame->planes[1] = plane_of(pixels, 1);
      frame->planes[2] = frame->planes[1];
      if (frame->planes[1].data != NULL) frame->planes[2].data++;
      return true;
    case kCVPixelFormatType_32BGRA:
      frame->format = ZXC_FORMAT_BGRA;
      frame->full_range = 1;
      frame->color_matrix = ZXC_MATRIX_BT601;
      frame->plane_count = 1;
      frame->planes[0].data = CVPixelBufferGetBaseAddress(pixels);
      frame->planes[0].width = frame->width;
      frame->planes[0].height = frame->height;
      frame->planes[0].row_stride =
          (int32_t)CVPixelBufferGetBytesPerRow(pixels);
      frame->planes[0].pixel_stride = 4;
      return true;
    default:
      return false;
  }
}

static void release_pixels(void* buffer) {
  const CVPixelBufferRef pixels = buffer;
  CVPixelBufferUnlockBaseAddress(pixels, kCVPixelBufferLock_ReadOnly);
  CVPixelBufferRelease(pixels);
}

static int32_t submit(zxc_session* session, void* buffer, int64_t time_ns,
                      int32_t rotation, int32_t mirrored) {
  const CVPixelBufferRef pixels = buffer;
  zxc_frame frame = {0};
  if (CVPixelBufferLockBaseAddress(pixels, kCVPixelBufferLock_ReadOnly) !=
      kCVReturnSuccess) {
    return ZXC_SUBMIT_REFUSED;
  }
  if (!describe(pixels, &frame)) {
    CVPixelBufferUnlockBaseAddress(pixels, kCVPixelBufferLock_ReadOnly);
    return ZXC_SUBMIT_REFUSED;
  }
  frame.time_ns = time_ns;
  frame.rotation = rotation;
  frame.mirrored = mirrored;
  CVPixelBufferRetain(pixels);
  return zxc_session_submit(session, &frame, release_pixels, pixels)
             ? ZXC_SUBMIT_OK
             : ZXC_SUBMIT_DISPOSED;
}

const zxc_platform* zxc_platform_functions(void) {
  static const zxc_platform functions = {
      zxc_session_start, zxc_session_stop, zxc_session_end, submit,
      zxc_session_is_disposed};
  return &functions;
}

#else

const zxc_platform* zxc_platform_functions(void) { return NULL; }

#endif
