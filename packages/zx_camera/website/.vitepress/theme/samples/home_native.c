// brightness.c: a native processor, on a thread of its own.
#include <stdlib.h>

#include "zxc_processor.h"

static void process(zxc_processor* self, const zxc_frame* frame,
                    zxc_context* context) {
  const zxc_plane* y = &frame->planes[0];  // the camera's buffer
  uint64_t sum = 0, count = 0;
  for (int32_t row = 0; row < y->height; row += 8) {
    const uint8_t* line = y->data + (ptrdiff_t)row * y->row_stride;
    for (int32_t x = 0; x < y->width; x += 8, count++) {
      sum += line[(ptrdiff_t)x * y->pixel_stride];
    }
  }
  const double brightness = (double)sum / (double)count / 255;
  context->emit(context, &brightness, sizeof brightness);
}

static void destroy(zxc_processor* self) { free(self); }

zxc_processor* brightness_create(void) {
  zxc_processor* me = calloc(1, sizeof *me);
  if (me == NULL) return NULL;
  me->abi_version = ZXC_ABI_VERSION;
  me->struct_size = sizeof *me;
  me->process = process;
  me->destroy = destroy;
  return me;
}
