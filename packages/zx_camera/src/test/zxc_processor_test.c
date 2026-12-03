// The helpers of zxc_processor.h, and the rule that structs may grow.
#include <stdio.h>
#include <stdlib.h>

#include "zxc_processor.h"

static int failures = 0;
static const double zero = 0;

#define CHECK(condition)                                          \
  do {                                                            \
    if (!(condition)) {                                           \
      fprintf(stderr, "%s:%d: %s\n", __FILE__, __LINE__, #condition); \
      failures++;                                                 \
    }                                                             \
  } while (0)

enum { WIDTH = 15, HEIGHT = 11, STRIDE = 20 };

static uint8_t pixels[STRIDE * HEIGHT * 2];

static zxc_frame nv12(void) {
  const uint8_t* uv = pixels + STRIDE * HEIGHT;
  zxc_frame frame;
  memset(&frame, 0, sizeof frame);
  frame.struct_size = sizeof frame;
  frame.format = ZXC_FORMAT_NV12;
  frame.width = WIDTH;
  frame.height = HEIGHT;
  frame.rotation = 90;
  frame.sequence = 7;
  frame.native_buffer = &frame;
  frame.plane_count = 3;
  frame.planes[0] = (zxc_plane){pixels, WIDTH, HEIGHT, STRIDE, 1};
  frame.planes[1] = (zxc_plane){uv, 8, 6, STRIDE, 2};
  frame.planes[2] = (zxc_plane){uv + 1, 8, 6, STRIDE, 2};
  return frame;
}

static void crops_to_even_coordinates(void) {
  const zxc_frame frame = nv12();
  zxc_frame part;
  CHECK(zxc_frame_crop(&frame, 3, 5, 4, 2, &part));
  // x 3..7 and y 5..7 grow to x 2..8 and y 4..8.
  CHECK(part.width == 6 && part.height == 4);
  CHECK(part.planes[0].data == pixels + 4 * STRIDE + 2);
  CHECK(part.planes[0].width == 6 && part.planes[0].height == 4);
  CHECK(part.planes[1].data == frame.planes[1].data + 2 * STRIDE + 2);
  CHECK(part.planes[2].data == part.planes[1].data + 1);
  CHECK(part.planes[1].width == 3 && part.planes[1].height == 2);
  CHECK(part.crop_x == 2 && part.crop_y == 4);
  CHECK(part.rotation == 90 && part.sequence == 7);
  CHECK(part.native_buffer == NULL);
}

static void crops_to_the_frame(void) {
  const zxc_frame frame = nv12();
  zxc_frame part;
  CHECK(zxc_frame_crop(&frame, -10, -10, 1000, 1000, &part));
  CHECK(part.width == WIDTH && part.height == HEIGHT);
  CHECK(part.planes[0].data == pixels);
  CHECK(part.planes[1].width == 8 && part.planes[1].height == 6);
  // The odd last column and row stay.
  CHECK(zxc_frame_crop(&frame, 14, 10, 1, 1, &part));
  CHECK(part.width == 1 && part.height == 1);
  CHECK(part.planes[1].width == 1 && part.planes[1].height == 1);
  CHECK(zxc_frame_crop(&frame, INT32_MIN, 0, INT32_MAX, 4, &part) == 0);
  CHECK(zxc_frame_crop(&frame, 2, 2, INT32_MAX, INT32_MAX, &part));
  CHECK(part.width == WIDTH - 2 && part.height == HEIGHT - 2);
}

static void refuses_an_empty_rectangle(void) {
  const zxc_frame frame = nv12();
  zxc_frame part;
  memset(&part, 0x55, sizeof part);
  const zxc_frame before = part;
  CHECK(!zxc_frame_crop(&frame, 4, 4, 0, 2, &part));
  CHECK(!zxc_frame_crop(&frame, 4, 4, 2, -2, &part));
  CHECK(!zxc_frame_crop(&frame, WIDTH + 1, 0, 2, 2, &part));
  CHECK(!zxc_frame_crop(&frame, -8, 0, 8, 2, &part));
  CHECK(memcmp(&before, &part, sizeof part) == 0);
}

static void crops_a_frame_of_a_newer_version(void) {
  struct {
    zxc_frame frame;
    uint64_t added;
  } newer;
  memset(&newer, 0, sizeof newer);
  newer.frame = nv12();
  newer.frame.struct_size = sizeof newer;
  zxc_frame part;
  CHECK(zxc_frame_crop(&newer.frame, 2, 2, 4, 4, &part));
  CHECK(part.struct_size == sizeof part && part.width == 4);
}

static void crops_in_place(void) {
  zxc_frame frame = nv12();
  CHECK(zxc_frame_crop(&frame, 2, 2, 8, 8, &frame));
  CHECK(zxc_frame_crop(&frame, 2, 2, 4, 4, &frame));
  CHECK(frame.crop_x == 4 && frame.crop_y == 4);
  CHECK(frame.width == 4 && frame.planes[0].data == pixels + 4 * STRIDE + 4);
}

static void refuses_an_unknown_format(void) {
  zxc_frame frame = nv12();
  zxc_frame part;
  frame.format = 8;
  CHECK(!zxc_frame_crop(&frame, 2, 2, 4, 4, &part));
}

// The top left quarter of the picture, in a 16 x 8 frame.
static void crops_the_picture(void) {
  static const struct {
    int32_t rotation, mirrored, x, y;
  } cases[] = {
      {0, 0, 0, 0},   {90, 0, 0, 4},  {180, 0, 8, 4}, {270, 0, 8, 0},
      {0, 1, 8, 0},   {90, 1, 0, 0},  {180, 1, 0, 4}, {270, 1, 8, 4},
  };
  for (size_t i = 0; i < sizeof cases / sizeof cases[0]; i++) {
    zxc_frame frame = nv12();
    zxc_frame part;
    frame.width = 16;
    frame.height = 8;
    frame.rotation = cases[i].rotation;
    frame.mirrored = cases[i].mirrored;
    CHECK(zxc_frame_crop_picture(&frame, 0, 0, 0.5, 0.5, &part));
    CHECK(part.crop_x == cases[i].x && part.crop_y == cases[i].y);
    CHECK(part.width == 8 && part.height == 4);
    CHECK(zxc_frame_crop_picture(&frame, -1, -1, 2, 2, &part));
    CHECK(part.width == 16 && part.height == 8);
    // Fractions without an exact value do not grow the rectangle.
    CHECK(zxc_frame_crop_picture(&frame, 1 - 0.75, 0.1 + 0.2 - 0.05, 0.75,
                                 0.75, &part));
    CHECK(part.crop_x == 4 && part.crop_y == 2);
    CHECK(part.width == 8 && part.height == 4);
    CHECK(!zxc_frame_crop_picture(&frame, 0.5, 0, 0.5, 1, &part));
    CHECK(!zxc_frame_crop_picture(&frame, 1.5, 0, 2, 1, &part));
    CHECK(!zxc_frame_crop_picture(&frame, 0.0 / zero, 0, 1, 1, &part));
  }
}

int main(void) {
  crops_to_even_coordinates();
  crops_to_the_frame();
  refuses_an_empty_rectangle();
  crops_a_frame_of_a_newer_version();
  crops_in_place();
  refuses_an_unknown_format();
  crops_the_picture();
  if (failures == 0) puts("ok");
  return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
