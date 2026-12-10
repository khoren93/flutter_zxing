/*
 * zx_camera: the C interface of native frame processors.
 *
 * A processor receives camera frames where they are in memory, without a copy,
 * on a thread of its own, and sends results to Dart. This header is all a
 * processor needs: copy it into your project. There is nothing to link.
 *
 *   typedef struct {
 *     zxc_processor base;  // first member
 *     int threshold;
 *   } my_processor;
 *
 *   static void my_process(zxc_processor* self, const zxc_frame* frame,
 *                          zxc_context* context) {
 *     my_processor* me = (my_processor*)self;
 *     ...
 *     context->emit(context, &result, sizeof result);
 *   }
 *
 *   static void my_destroy(zxc_processor* self) { free(self); }
 *
 *   zxc_processor* my_processor_create(void) {
 *     my_processor* me = calloc(1, sizeof *me);
 *     if (me == NULL) return NULL;
 *     me->base.abi_version = ZXC_ABI_VERSION;
 *     me->base.struct_size = sizeof me->base;
 *     me->base.destroy = my_destroy;
 *     me->base.process = my_process;
 *     return &me->base;
 *   }
 *
 * Compatibility, within an ABI version:
 *   - zxc_frame, zxc_context and zxc_processor may grow at the end. struct_size
 *     tells how much of one the other side knows: read a field added later only
 *     if struct_size covers it. zxc_plane never changes.
 *   - A processor gets only the formats listed here, unless it asks for others
 *     through a field added later.
 * ZXC_ABI_VERSION changes only if that is not enough. A processor of a version
 * the camera does not support is refused and destroyed; the first three fields
 * of zxc_processor are the same in all versions.
 */
#ifndef ZXC_PROCESSOR_H
#define ZXC_PROCESSOR_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#ifdef __cplusplus
extern "C" {
#endif

#define ZXC_ABI_VERSION 1u

/* Layout of the pixels of a frame: zxc_frame.format. */
enum {
  /* One plane: 8 bits of brightness. */
  ZXC_FORMAT_GRAY = 1,
  /* YUV 4:2:0 in three planes, Y, U and V, with any strides. The next three
   * are special cases of it, described by the same three planes: code that
   * follows the strides reads all four. */
  ZXC_FORMAT_YUV420 = 2,
  /* Y, then interleaved UV: planes[1].data is the interleaved plane. */
  ZXC_FORMAT_NV12 = 3,
  /* Y, then interleaved VU: planes[2].data is the interleaved plane. */
  ZXC_FORMAT_NV21 = 4,
  /* Separate Y, U and V planes with a pixel stride of 1. */
  ZXC_FORMAT_I420 = 5,
  /* One plane, 4 bytes per pixel, in memory in the order of the name. */
  ZXC_FORMAT_RGBA = 6,
  ZXC_FORMAT_BGRA = 7
};

/* How YUV values become colors: zxc_frame.color_matrix. */
enum {
  ZXC_MATRIX_BT601 = 1,
  ZXC_MATRIX_BT709 = 2,
  ZXC_MATRIX_BT2020 = 3
};

/*
 * One plane of a frame. The value at (x, y) is
 * data[y * row_stride + x * pixel_stride].
 *
 * Only the pixels themselves are readable for certain: the last row may end
 * right after its last pixel, before row_stride does.
 */
typedef struct zxc_plane {
  const uint8_t* data;
  int32_t width;        /* Pixels in a row; for U and V half the frame's, */
  int32_t height;       /* rounded up. Rows: the same. */
  int32_t row_stride;   /* Bytes from a row to the next. */
  int32_t pixel_stride; /* Bytes from a pixel to the next in a row. */
} zxc_plane;

/*
 * A camera frame, read only, valid until process() returns. Copy what you need
 * longer: the camera has only a few buffers.
 *
 * Frames come as the sensor delivers them, usually landscape, and never
 * mirrored: text in them reads the right way round. `rotation`, then
 * `mirrored`, turn them into the picture: what the preview shows.
 */
typedef struct zxc_frame {
  uint32_t struct_size;
  int32_t format; /* ZXC_FORMAT_... */
  int32_t width;
  int32_t height;
  int32_t crop_x; /* Where the pixels are in the whole frame: 0, 0 until */
  int32_t crop_y; /* the frame is cropped. */
  int32_t rotation;     /* Clockwise: 0, 90, 180 or 270. */
  int32_t mirrored;     /* 1: the preview mirrors the picture left to right. */
  int32_t color_matrix; /* ZXC_MATRIX_... */
  int32_t full_range;   /* 1: YUV values use 0 to 255; 0: 16 to 235 (240). */
  /* When the frame was captured, in nanoseconds of the system's monotonic
   * clock: CLOCK_MONOTONIC on Android and Linux, CLOCK_UPTIME_RAW on Apple
   * platforms, QueryPerformanceCounter on Windows. */
  int64_t time_ns;
  /* Counts the frames of the camera, also those this processor did not get.
   * Goes on when the camera is closed and opened again. */
  uint64_t sequence;
  /* The buffer behind the planes, for the GPU and the platform's own
   * frameworks: a CVPixelBufferRef on Apple platforms (locked for reading).
   * NULL on Android for now, and in a cropped frame. Not to be retained past
   * process(). */
  void* native_buffer;
  int32_t plane_count; /* 1 to 3 */
  int32_t reserved;
  zxc_plane planes[3];
} zxc_frame;

/* What a processor can ask for. Valid during the call it is given to, on the
 * thread of that call. */
typedef struct zxc_context zxc_context;
struct zxc_context {
  uint32_t struct_size;
  uint32_t reserved;
  /* Sends a result to Dart; the data is copied. Any number per frame. If Dart
   * falls behind, the results of all but the last 8 frames that had any are
   * dropped, and counted. Does nothing outside process(). */
  void (*emit)(zxc_context* context, const void* data, size_t size);
  /* Reports an error, a UTF-8 message, to Dart. Frames keep coming. Waits for
   * Dart in the same line as results do. */
  void (*fail)(zxc_context* context, const char* message);
};

/*
 * A frame processor. All functions are called on one thread, one at a time,
 * which belongs to this processor alone and has a stack of 2 MB. On Android it
 * is not attached to the Java VM. C++ exceptions must not leave them.
 *
 * A frame that arrives while process() is busy replaces the one waiting: a slow
 * processor skips frames and slows down neither the camera nor the preview.
 *
 * Passing a processor to the camera hands it over: the camera destroys it, also
 * if it refuses it. Only one that it has already, and has not destroyed yet, is
 * refused and left alone.
 */
typedef struct zxc_processor zxc_processor;
struct zxc_processor {
  uint32_t abi_version; /* ZXC_ABI_VERSION */
  uint32_t struct_size; /* sizeof(zxc_processor) */
  /* Called once, after the last call to the others: frees the processor. A
   * refused processor is destroyed on the thread that offered it. */
  void (*destroy)(zxc_processor* self);
  /* Processes a frame. */
  void (*process)(zxc_processor* self, const zxc_frame* frame,
                  zxc_context* context);
  /* Optional. A message sent from Dart, between two frames: a way to change
   * settings without locks. The data is valid until it returns. Messages come
   * in order, also while there are no frames, and before any frame that
   * arrives after they were sent. */
  void (*message)(zxc_processor* self, const void* data, size_t size,
                  zxc_context* context);
};

/*
 * The part of a frame inside a rectangle, without a copy; `out` may be `frame`.
 * The rectangle is grown to even coordinates, as YUV 4:2:0 needs, and cut to
 * the frame: crop_x and crop_y of `out` tell where it begins. Returns 0, and
 * leaves `out` alone, if nothing is left or the format is unknown.
 */
static inline int zxc_frame_crop(const zxc_frame* frame, int32_t x, int32_t y,
                                 int32_t width, int32_t height,
                                 zxc_frame* out) {
  int64_t right = (int64_t)x + width;
  int64_t bottom = (int64_t)y + height;
  int32_t i;
  zxc_frame part;
  if (frame->format < ZXC_FORMAT_GRAY || frame->format > ZXC_FORMAT_BGRA) {
    return 0;
  }
  if (width <= 0 || height <= 0) return 0;
  if (x < 0) x = 0;
  if (y < 0) y = 0;
  x -= x % 2;
  y -= y % 2;
  if (right % 2 != 0) right++;
  if (bottom % 2 != 0) bottom++;
  if (right > frame->width) right = frame->width;
  if (bottom > frame->height) bottom = frame->height;
  if (right <= x || bottom <= y) return 0;

  /* The frame may come from an older or a newer zx_camera than this header. */
  memset(&part, 0, sizeof part);
  memcpy(&part, frame,
         frame->struct_size < sizeof part ? frame->struct_size : sizeof part);
  part.struct_size = (uint32_t)sizeof part;
  part.width = (int32_t)(right - x);
  part.height = (int32_t)(bottom - y);
  part.crop_x += x;
  part.crop_y += y;
  part.native_buffer = NULL;
  for (i = 0; i < part.plane_count; i++) {
    zxc_plane* plane = &part.planes[i];
    int32_t half = i == 0 ? 1 : 2;
    plane->data += (ptrdiff_t)(y / half) * plane->row_stride +
                   (ptrdiff_t)(x / half) * plane->pixel_stride;
    plane->width = (part.width + half - 1) / half;
    plane->height = (part.height + half - 1) / half;
  }
  *out = part;
  return 1;
}

/*
 * The part of a whole frame inside a rectangle of the picture, given in
 * fractions from (0, 0), the top left of the preview, to (1, 1): a window on
 * the screen stays in its place whichever way the frames come. See
 * zxc_frame_crop for the rest.
 */
static inline int zxc_frame_crop_picture(const zxc_frame* frame, double left,
                                         double top, double right,
                                         double bottom, zxc_frame* out) {
  double x0, y0, x1, y1, swap;
  if (!(left < right && top < bottom)) return 0; /* Also if one is NaN. */
  if (left < 0) left = 0;
  if (top < 0) top = 0;
  if (right > 1) right = 1;
  if (bottom > 1) bottom = 1;
  if (!(left < right && top < bottom)) return 0;
  if (frame->mirrored) {
    swap = left;
    left = 1 - right;
    right = 1 - swap;
  }
  switch (frame->rotation) {
    case 90:
      x0 = top, x1 = bottom, y0 = 1 - right, y1 = 1 - left;
      break;
    case 180:
      x0 = 1 - right, x1 = 1 - left, y0 = 1 - bottom, y1 = 1 - top;
      break;
    case 270:
      x0 = 1 - bottom, x1 = 1 - top, y0 = left, y1 = right;
      break;
    default:
      x0 = left, x1 = right, y0 = top, y1 = bottom;
      break;
  }
  x0 *= frame->width;
  x1 *= frame->width;
  y0 *= frame->height;
  y1 *= frame->height;
  {
    /* Rounded outwards, but not over a pixel it touches only by rounding. */
    const double touch = 1e-6;
    const int32_t x = (int32_t)(x0 + touch);
    const int32_t y = (int32_t)(y0 + touch);
    const int32_t w = (int32_t)(x1 + 1 - touch) - x;
    const int32_t h = (int32_t)(y1 + 1 - touch) - y;
    return zxc_frame_crop(frame, x, y, w, h, out);
  }
}

#ifdef __cplusplus
}
#endif

#endif /* ZXC_PROCESSOR_H */
