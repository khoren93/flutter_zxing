// Frames of pixel buffers.
#include <CoreVideo/CoreVideo.h>

#include "check.h"
#include "zxc_internal.h"

static bool post(int64_t port, void* message) {
  (void)port, (void)message;
  return true;
}

static int32_t released;

static void on_release(void* pixels, const void* base) {
  (void)base;
  released++;
  free(pixels);
}

// A buffer whose rows are longer than its pixels, as those of cameras are.
static CVPixelBufferRef create(OSType type, int32_t width, int32_t height) {
  CVPixelBufferRef pixels = NULL;
  if (type == kCVPixelFormatType_32BGRA) {
    const size_t row = (size_t)width * 4 + 64;
    uint8_t* bytes = calloc((size_t)height, row);
    bytes[row] = 7;
    CVPixelBufferCreateWithBytes(NULL, (size_t)width, (size_t)height, type,
                                 bytes, row, on_release, bytes, NULL, &pixels);
    return pixels;
  }
  CVPixelBufferCreate(NULL, (size_t)width, (size_t)height, type, NULL, &pixels);
  return pixels;
}

static zxc_frame seen;
static const void* seen_plane;
static const void* seen_chroma;

static void test_frame(const zxc_platform* functions, OSType type,
                       int32_t format, int32_t full_range, int32_t planes) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_session* session = zxc_session_create(camera);
  zxc_task* task = zxc_task_create(camera, 1);
  CVPixelBufferRef pixels = create(type, 64, 48);
  const zxc_frame* frame;
  CFIndex count;
  CVBufferSetAttachment(pixels, kCVImageBufferYCbCrMatrixKey,
                        kCVImageBufferYCbCrMatrix_ITU_R_709_2,
                        kCVAttachmentMode_ShouldPropagate);
  zxc_task_expect_isolate(task);
  CHECK(zxc_task_attach(task, 2));
  functions->start(session, 4);
  count = CFGetRetainCount(pixels);
  CHECK(functions->submit(session, pixels, 5, 90, 1) == ZXC_SUBMIT_OK);
  CHECK(CFGetRetainCount(pixels) == count + 1);
  frame = zxc_task_take_frame(task);
  CHECK(frame != NULL);
  if (frame != NULL) {
    CHECK(zxc_frame_is_sound(frame));
    seen = *frame;
    seen_plane = seen.planes[0].data;
    seen_chroma = seen.planes[1].data;
    CHECK(seen.format == format && seen.full_range == full_range);
    CHECK(seen.width == 64 && seen.height == 48);
    CHECK(seen.rotation == 90 && seen.mirrored == 1 && seen.time_ns == 5);
    CHECK(seen.native_buffer == pixels && seen.plane_count == planes);
    if (planes == 3) {
      CHECK(seen.color_matrix == ZXC_MATRIX_BT709);
      CHECK(seen_plane == CVPixelBufferGetBaseAddressOfPlane(pixels, 0));
      CHECK(seen_chroma == CVPixelBufferGetBaseAddressOfPlane(pixels, 1));
      CHECK(seen.planes[2].data == seen.planes[1].data + 1);
    } else {
      CHECK(seen.planes[0].data[seen.planes[0].row_stride] == 7);
    }
  }
  zxc_task_finish_frame(task, false);
  CHECK(CFGetRetainCount(pixels) == count);

  // Nobody wants it.
  zxc_task_set_enabled(task, false);
  CHECK(functions->submit(session, pixels, 6, 0, 0) == ZXC_SUBMIT_OK);
  CHECK(CFGetRetainCount(pixels) == count);

  // Held after the end of everything.
  zxc_task_set_enabled(task, true);
  functions->submit(session, pixels, 7, 0, 0);
  CHECK(zxc_task_take_frame(task) != NULL);
  zxc_camera_dispose(camera);
  CHECK(functions->submit(session, pixels, 8, 0, 0) == ZXC_SUBMIT_DISPOSED);
  functions->stop(session);
  functions->end(session);
  CHECK(CFGetRetainCount(pixels) == count + 1);
  zxc_task_detach(task);
  CHECK(CFGetRetainCount(pixels) == count);
  zxc_task_release(task);
  zxc_camera_release(camera);
  CVPixelBufferRelease(pixels);
}

static void test_refused(const zxc_platform* functions) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_session* session = zxc_session_create(camera);
  CVPixelBufferRef pixels = create(kCVPixelFormatType_32ARGB, 8, 8);
  const CFIndex count = CFGetRetainCount(pixels);
  zxc_camera_stats stats;
  functions->start(session, 4);
  CHECK(functions->submit(session, pixels, 1, 0, 0) == ZXC_SUBMIT_REFUSED);
  CHECK(CFGetRetainCount(pixels) == count);
  zxc_camera_get_stats(camera, &stats);
  CHECK(stats.delivered == 0);
  CHECK(!functions->is_disposed(session));
  zxc_camera_dispose(camera);
  CHECK(functions->is_disposed(session));
  functions->end(session);
  zxc_camera_release(camera);
  CVPixelBufferRelease(pixels);
}

int main(void) {
  const zxc_platform* functions = zxc_platform_functions();
  test_frame(functions, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
             ZXC_FORMAT_NV12, 0, 3);
  test_frame(functions, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
             ZXC_FORMAT_NV12, 1, 3);
  test_frame(functions, kCVPixelFormatType_32BGRA, ZXC_FORMAT_BGRA, 1, 1);
  CHECK(released == 1);
  test_refused(functions);
  return finish();
}
