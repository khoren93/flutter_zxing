// The work the comparison does on every frame. See works.c.
#ifndef WORKS_H
#define WORKS_H

#include <stddef.h>
#include <stdint.h>

#ifdef _WIN32
#define WORKS_EXPORT __declspec(dllexport)
#else
#define WORKS_EXPORT __attribute__((visibility("default")))
#endif

enum {
  WORKS_NONE = 0,
  WORKS_BRIGHTNESS = 1,
  WORKS_EDGES = 2,
  WORKS_BLUR = 3,
  WORKS_RGBA = 4
};

// A YUV 4:2:0 picture: Y, and U and V with the same strides. U and V may be
// NULL when the work needs only Y.
typedef struct works_image {
  const uint8_t* y;
  const uint8_t* u;
  const uint8_t* v;
  int32_t width;
  int32_t height;
  int32_t y_stride;
  int32_t uv_stride;  // Bytes from a row of U or V to the next.
  int32_t uv_step;    // Bytes from a pixel of U or V to the next.
} works_image;

// Where the work writes its pixels, kept from frame to frame.
typedef struct works_buffer {
  uint8_t* data;
  size_t size;
} works_buffer;

// Does [work] on [image] and returns a number of the result.
WORKS_EXPORT double works_run(int32_t work, const works_image* image,
                              works_buffer* buffer);
WORKS_EXPORT void works_buffer_free(works_buffer* buffer);

// [image] made smaller and turned upright, for the works of OpenCV: turned
// [rotation] degrees clockwise (0, 90, 180 or 270), then [out_width] by
// [out_height] pixels, each the nearest of the turned picture. [channels] is
// 1 for gray (Y alone, U and V may be NULL) or 3 for BGR, BT.601 video range.
// Writes [out_width] * [channels] bytes a row to [out].
WORKS_EXPORT void works_upright(const works_image* image, int32_t rotation,
                                int32_t channels, uint8_t* out,
                                int32_t out_width, int32_t out_height);

// The last result of [work], on either side; -1 before the first.
WORKS_EXPORT double works_last(int32_t work);

// The same work as a zx_camera processor (a zxc_processor*).
WORKS_EXPORT struct zxc_processor* works_processor_create(int32_t work);

// The CPU time of the process so far, user and system, in seconds.
WORKS_EXPORT double works_cpu_seconds(void);

// The energy the app has used so far, as the system counts it, in joules;
// -1 where the system does not count it (it does on Apple's arm64 chips).
WORKS_EXPORT double works_energy_joules(void);

// Gives the free memory of the C heap back to the system, where it can.
WORKS_EXPORT void works_trim(void);

// The model of the device, such as "Google Pixel 4a", "iPhone18,2" or
// "Mac14,9".
WORKS_EXPORT int32_t works_device_model(char* out, int32_t size);

#endif
