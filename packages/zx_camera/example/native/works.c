// The work the comparison does on every frame, the same code for both camera
// plugins: zx_camera runs it in a native processor on the frame where it is,
// the camera plugin calls it through FFI on a copy of the frame's bytes.
#include "works.h"

#include <stdlib.h>
#include <string.h>

#if defined(__APPLE__)
#include <TargetConditionals.h>
#include <mach/mach.h>
#include <malloc/malloc.h>
#include <sys/sysctl.h>
#elif defined(__ANDROID__)
#include <dlfcn.h>
#include <malloc.h>
#include <stdio.h>
#include <sys/system_properties.h>
#elif defined(__linux__)
#include <malloc.h>
#include <stdio.h>
#elif defined(_WIN32)
#include <windows.h>
#pragma comment(lib, "advapi32.lib")
#endif

#ifndef _WIN32
#include <sys/resource.h>
#endif

#include "zxc_processor.h"

// The pixels the work writes: one buffer, grown when a frame needs more.
static uint8_t* room(works_buffer* buffer, size_t size) {
  if (buffer->size < size) {
    free(buffer->data);
    buffer->data = (uint8_t*)malloc(size);
    buffer->size = buffer->data != NULL ? size : 0;
  }
  return buffer->data;
}

static double brightness(const works_image* image) {
  uint64_t sum = 0;
  for (int32_t y = 0; y < image->height; y++) {
    const uint8_t* row = image->y + (ptrdiff_t)y * image->y_stride;
    for (int32_t x = 0; x < image->width; x++) sum += row[x];
  }
  return (double)sum / ((double)image->width * image->height) / 255;
}

// Sobel: how strong the edge is at every pixel; the share of strong ones.
static double edges(const works_image* image, works_buffer* buffer) {
  const int32_t w = image->width;
  const int32_t h = image->height;
  uint8_t* out = room(buffer, (size_t)w * h);
  if (out == NULL || w < 3 || h < 3) return 0;
  uint64_t strong = 0;
  for (int32_t y = 1; y < h - 1; y++) {
    const uint8_t* up = image->y + (ptrdiff_t)(y - 1) * image->y_stride;
    const uint8_t* mid = up + image->y_stride;
    const uint8_t* down = mid + image->y_stride;
    uint8_t* row = out + (ptrdiff_t)y * w;
    for (int32_t x = 1; x < w - 1; x++) {
      const int gx = (up[x + 1] + 2 * mid[x + 1] + down[x + 1]) -
                     (up[x - 1] + 2 * mid[x - 1] + down[x - 1]);
      const int gy = (down[x - 1] + 2 * down[x] + down[x + 1]) -
                     (up[x - 1] + 2 * up[x] + up[x + 1]);
      int m = (gx < 0 ? -gx : gx) + (gy < 0 ? -gy : gy);
      if (m > 255) m = 255;
      row[x] = (uint8_t)m;
      strong += m > 64;
    }
  }
  return (double)strong / ((double)(w - 2) * (h - 2));
}

// A 3×3 Gaussian blur, 1 2 1 each way; the mean of the result.
static double blur(const works_image* image, works_buffer* buffer) {
  const int32_t w = image->width;
  const int32_t h = image->height;
  uint8_t* out = room(buffer, (size_t)w * h);
  if (out == NULL || w < 3 || h < 3) return 0;
  uint64_t sum = 0;
  for (int32_t y = 1; y < h - 1; y++) {
    const uint8_t* up = image->y + (ptrdiff_t)(y - 1) * image->y_stride;
    const uint8_t* mid = up + image->y_stride;
    const uint8_t* down = mid + image->y_stride;
    uint8_t* row = out + (ptrdiff_t)y * w;
    for (int32_t x = 1; x < w - 1; x++) {
      const int v = up[x - 1] + 2 * up[x] + up[x + 1] +
                    2 * (mid[x - 1] + 2 * mid[x] + mid[x + 1]) +
                    down[x - 1] + 2 * down[x] + down[x + 1];
      row[x] = (uint8_t)((v + 8) >> 4);
      sum += row[x];
    }
  }
  return (double)sum / ((double)(w - 2) * (h - 2)) / 255;
}

static uint8_t clamp(int v) {
  return (uint8_t)(v < 0 ? 0 : v > 255 ? 255 : v);
}

// YUV 4:2:0 to RGBA, BT.601 video range, in plain C.
static double rgba(const works_image* image, works_buffer* buffer) {
  const int32_t w = image->width;
  const int32_t h = image->height;
  uint8_t* out = room(buffer, (size_t)w * h * 4);
  if (out == NULL) return 0;
  for (int32_t y = 0; y < h; y++) {
    const uint8_t* ys = image->y + (ptrdiff_t)y * image->y_stride;
    const uint8_t* us = image->u + (ptrdiff_t)(y / 2) * image->uv_stride;
    const uint8_t* vs = image->v + (ptrdiff_t)(y / 2) * image->uv_stride;
    uint8_t* row = out + (ptrdiff_t)y * w * 4;
    for (int32_t x = 0; x < w; x++) {
      const int c = 298 * (ys[x] - 16);
      const int d = us[(ptrdiff_t)(x / 2) * image->uv_step] - 128;
      const int e = vs[(ptrdiff_t)(x / 2) * image->uv_step] - 128;
      row[x * 4] = clamp((c + 409 * e + 128) >> 8);
      row[x * 4 + 1] = clamp((c - 100 * d - 208 * e + 128) >> 8);
      row[x * 4 + 2] = clamp((c + 516 * d + 128) >> 8);
      row[x * 4 + 3] = 255;
    }
  }
  const uint8_t* middle = out + ((size_t)(h / 2) * w + w / 2) * 4;
  return (middle[0] + middle[1] + middle[2]) / (3.0 * 255);
}

void works_upright(const works_image* image, int32_t rotation,
                   int32_t channels, uint8_t* out, int32_t out_width,
                   int32_t out_height) {
  const int32_t w = image->width;
  const int32_t h = image->height;
  const int turned = rotation == 90 || rotation == 270;
  // The size of the picture upright.
  const int32_t uw = turned ? h : w;
  const int32_t uh = turned ? w : h;
  for (int32_t oy = 0; oy < out_height; oy++) {
    const int32_t py = (int32_t)(((int64_t)oy * 2 + 1) * uh / (2 * out_height));
    uint8_t* row = out + (ptrdiff_t)oy * out_width * channels;
    for (int32_t ox = 0; ox < out_width; ox++) {
      const int32_t px =
          (int32_t)(((int64_t)ox * 2 + 1) * uw / (2 * out_width));
      // The pixel of the frame at (px, py) of the upright picture.
      int32_t x, y;
      switch (rotation) {
        case 90: x = py; y = h - 1 - px; break;
        case 180: x = w - 1 - px; y = h - 1 - py; break;
        case 270: x = w - 1 - py; y = px; break;
        default: x = px; y = py; break;
      }
      const uint8_t luma = image->y[(ptrdiff_t)y * image->y_stride + x];
      if (channels == 1) {
        row[ox] = luma;
        continue;
      }
      const ptrdiff_t uv =
          (ptrdiff_t)(y / 2) * image->uv_stride + (ptrdiff_t)(x / 2) * image->uv_step;
      const int c = 298 * (luma - 16);
      const int d = image->u[uv] - 128;
      const int e = image->v[uv] - 128;
      row[ox * 3] = clamp((c + 516 * d + 128) >> 8);
      row[ox * 3 + 1] = clamp((c - 100 * d - 208 * e + 128) >> 8);
      row[ox * 3 + 2] = clamp((c + 409 * e + 128) >> 8);
    }
  }
}

// The last result, of either plugin's side: the app shows it.
static volatile int32_t last_work = -1;
static volatile double last_result;

double works_run(int32_t work, const works_image* image,
                 works_buffer* buffer) {
  double result;
  switch (work) {
    case WORKS_BRIGHTNESS:
      result = brightness(image);
      break;
    case WORKS_EDGES:
      result = edges(image, buffer);
      break;
    case WORKS_BLUR:
      result = blur(image, buffer);
      break;
    case WORKS_RGBA:
      result = rgba(image, buffer);
      break;
    default:
      return 0;
  }
  last_result = result;
  last_work = work;
  return result;
}

double works_last(int32_t work) {
  return last_work == work ? last_result : -1;
}

void works_buffer_free(works_buffer* buffer) {
  free(buffer->data);
  buffer->data = NULL;
  buffer->size = 0;
}

// The same work as a processor of zx_camera.

typedef struct {
  zxc_processor base;
  int32_t work;
  works_buffer buffer;
  volatile double last;  // Keeps the result, so the work is not optimized away.
} processor;

static void process(zxc_processor* self, const zxc_frame* frame,
                    zxc_context* context) {
  processor* me = (processor*)self;
  if (frame->format == ZXC_FORMAT_RGBA || frame->format == ZXC_FORMAT_BGRA ||
      frame->plane_count < 1) {
    context->fail(context, "the frame is not YUV");
    return;
  }
  if (me->work == WORKS_NONE) return;
  const int yuv = frame->plane_count == 3;
  if (me->work == WORKS_RGBA && !yuv) {
    context->fail(context, "the frame has no color");
    return;
  }
  const works_image image = {
      .y = frame->planes[0].data,
      .u = yuv ? frame->planes[1].data : NULL,
      .v = yuv ? frame->planes[2].data : NULL,
      .width = frame->width,
      .height = frame->height,
      .y_stride = frame->planes[0].row_stride,
      .uv_stride = yuv ? frame->planes[1].row_stride : 0,
      .uv_step = yuv ? frame->planes[1].pixel_stride : 0,
  };
  me->last = works_run(me->work, &image, &me->buffer);
}

static void message(zxc_processor* self, const void* data, size_t size,
                    zxc_context* context) {
  (void)self;
  (void)data;
  (void)size;
  context->fail(context, "the processor takes no messages");
}

static void destroy(zxc_processor* self) {
  processor* me = (processor*)self;
  works_buffer_free(&me->buffer);
  free(me);
}

zxc_processor* works_processor_create(int32_t work) {
  processor* me = (processor*)calloc(1, sizeof *me);
  if (me == NULL) return NULL;
  me->base.abi_version = ZXC_ABI_VERSION;
  me->base.struct_size = sizeof me->base;
  me->base.destroy = destroy;
  me->base.process = process;
  me->base.message = message;
  me->work = work;
  return &me->base;
}

// What the comparison measures besides.

double works_cpu_seconds(void) {
#ifdef _WIN32
  FILETIME created, exited, kernel, user;
  if (!GetProcessTimes(GetCurrentProcess(), &created, &exited, &kernel,
                       &user)) {
    return 0;
  }
  // In units of 100 ns.
  const ULONGLONG ticks =
      (((ULONGLONG)kernel.dwHighDateTime << 32) | kernel.dwLowDateTime) +
      (((ULONGLONG)user.dwHighDateTime << 32) | user.dwLowDateTime);
  return (double)ticks / 1e7;
#else
  struct rusage usage;
  if (getrusage(RUSAGE_SELF, &usage) != 0) return 0;
  return (double)usage.ru_utime.tv_sec + usage.ru_utime.tv_usec / 1e6 +
         (double)usage.ru_stime.tv_sec + usage.ru_stime.tv_usec / 1e6;
#endif
}

double works_energy_joules(void) {
#if defined(__APPLE__) && defined(__arm64__)
  // The system's estimate for the app, which counts what kind of core and
  // what clock its work ran on.
  task_power_info_v2_data_t info;
  mach_msg_type_number_t count = TASK_POWER_INFO_V2_COUNT;
  if (task_info(mach_task_self(), TASK_POWER_INFO_V2, (task_info_t)&info,
                &count) != KERN_SUCCESS) {
    return -1;
  }
  return (double)info.task_energy / 1e9;
#else
  return -1;
#endif
}

void works_trim(void) {
#if defined(__APPLE__)
  malloc_zone_pressure_relief(NULL, 0);
#elif defined(__ANDROID__) && defined(M_PURGE)
  // mallopt is there from Android 8 (API 26), the example from API 24.
  int (*option)(int, int) = (int (*)(int, int))dlsym(RTLD_DEFAULT, "mallopt");
  if (option != NULL) option(M_PURGE, 0);
#elif defined(__linux__)
  malloc_trim(0);
#endif
}

int32_t works_device_model(char* out, int32_t size) {
  if (size <= 0) return 0;
  out[0] = 0;
#if defined(__APPLE__)
  // A Mac names its model in hw.model ("Mac14,9"), a phone in hw.machine.
  size_t length = (size_t)size;
  const char* name = TARGET_OS_OSX ? "hw.model" : "hw.machine";
  if (sysctlbyname(name, out, &length, NULL, 0) != 0) out[0] = 0;
#elif defined(__ANDROID__)
  char maker[PROP_VALUE_MAX] = {0};
  char model[PROP_VALUE_MAX] = {0};
  __system_property_get("ro.product.manufacturer", maker);
  __system_property_get("ro.product.model", model);
  snprintf(out, (size_t)size, "%s %s", maker, model);
#elif defined(__linux__)
  // What the maker calls the computer ("XPS 13 9310"), as on Windows; of a
  // board without it, what its device tree says ("Raspberry Pi 5 Model B").
  static const char* const kNames[] = {"/sys/class/dmi/id/product_name",
                                       "/proc/device-tree/model"};
  for (size_t i = 0; i < sizeof kNames / sizeof kNames[0] && !out[0]; i++) {
    FILE* file = fopen(kNames[i], "r");
    if (file == NULL) continue;
    if (fgets(out, size, file) == NULL) out[0] = 0;
    fclose(file);
    out[strcspn(out, "\n")] = 0;
  }
#elif defined(_WIN32)
  // What the maker calls the computer ("Macmini7,1", "XPS 13 9310").
  DWORD length = (DWORD)size;
  if (RegGetValueA(HKEY_LOCAL_MACHINE, "SYSTEM\\HardwareConfig\\Current",
                   "SystemProductName", RRF_RT_REG_SZ, NULL, out,
                   &length) != ERROR_SUCCESS) {
    out[0] = 0;
  }
#endif
  out[size - 1] = 0;
  return (int32_t)strlen(out);
}
