// A native processor: sends the mean brightness of every frame to Dart.
#include <stdlib.h>

#include "zxc_processor.h"

typedef struct {
  zxc_processor base;
  int32_t step;  // Looks at every step-th pixel and row.
} mean_brightness;

static void process(zxc_processor* self, const zxc_frame* frame,
                    zxc_context* context) {
  const mean_brightness* me = (const mean_brightness*)self;
  const zxc_plane* plane = &frame->planes[0];
  // Y; of RGBA or BGRA, as browsers may give, green: near enough to it.
  const int green = frame->format == ZXC_FORMAT_RGBA ||
                    frame->format == ZXC_FORMAT_BGRA;
  uint64_t sum = 0;
  uint64_t count = 0;
  for (int32_t y = 0; y < plane->height; y += me->step) {
    const uint8_t* row =
        plane->data + (ptrdiff_t)y * plane->row_stride + green;
    for (int32_t x = 0; x < plane->width; x += me->step) {
      sum += row[(ptrdiff_t)x * plane->pixel_stride];
      count++;
    }
  }
  const double mean = (double)sum / (double)count / 255;
  context->emit(context, &mean, sizeof mean);
}

static void message(zxc_processor* self, const void* data, size_t size,
                    zxc_context* context) {
  int32_t step = 0;
  if (size == sizeof step) memcpy(&step, data, sizeof step);
  if (step > 0) {
    ((mean_brightness*)self)->step = step;
  } else {
    context->fail(context, "the step is a positive int32_t");
  }
}

static void destroy(zxc_processor* self) { free(self); }

#ifdef _WIN32
__declspec(dllexport)
#endif
zxc_processor* mean_brightness_create(void);

zxc_processor* mean_brightness_create(void) {
  mean_brightness* me = (mean_brightness*)calloc(1, sizeof *me);
  if (me == NULL) return NULL;
  me->base.abi_version = ZXC_ABI_VERSION;
  me->base.struct_size = sizeof me->base;
  me->base.destroy = destroy;
  me->base.process = process;
  me->base.message = message;
  me->step = 4;
  return &me->base;
}
