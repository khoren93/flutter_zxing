// Images against a plain reference: one pixel at a time, with exact weights.
#include <math.h>

#include "check.h"
#include "zxc_internal.h"

// A picture of floating point channels.
typedef struct picture {
  int32_t width;
  int32_t height;
  int32_t channels;
  double* values;
} picture;

static picture picture_create(int32_t width, int32_t height, int32_t channels) {
  const picture p = {
      width, height, channels,
      calloc((size_t)width * (size_t)height * (size_t)channels,
             sizeof(double))};
  return p;
}

static double* at(const picture* p, int32_t x, int32_t y) {
  return p->values + (y * p->width + x) * p->channels;
}

// The share of source pixel `k` in pixel `i`, when `from` become `to`.
static double share(int32_t i, int32_t k, int32_t from, int32_t to) {
  if (from > to) {
    const double begin = (double)i * from / to;
    const double end = (double)(i + 1) * from / to;
    const double covered = fmin(end, k + 1) - fmax(begin, k);
    return fmax(covered, 0) * to / from;
  }
  const double center = fmin(fmax((i + 0.5) * from / to - 0.5, 0), from - 1);
  return fmax(0, 1 - fabs(center - k));
}

static picture scaled(const picture* p, int32_t width, int32_t height) {
  const picture out = picture_create(width, height, p->channels);
  for (int32_t y = 0; y < height; y++) {
    for (int32_t x = 0; x < width; x++) {
      for (int32_t sy = 0; sy < p->height; sy++) {
        const double by_row = share(y, sy, p->height, height);
        for (int32_t sx = 0; by_row > 0 && sx < p->width; sx++) {
          const double weight = by_row * share(x, sx, p->width, width);
          for (int32_t c = 0; c < p->channels; c++) {
            at(&out, x, y)[c] += weight * at(p, sx, sy)[c];
          }
        }
      }
    }
  }
  return out;
}

static picture turned(const picture* p, int32_t rotation) {
  const bool sideways = rotation % 180 != 0;
  const picture out =
      picture_create(sideways ? p->height : p->width,
                     sideways ? p->width : p->height, p->channels);
  for (int32_t y = 0; y < out.height; y++) {
    for (int32_t x = 0; x < out.width; x++) {
      const int32_t sx = rotation == 0     ? x
                         : rotation == 90  ? y
                         : rotation == 180 ? p->width - 1 - x
                                           : p->width - 1 - y;
      const int32_t sy = rotation == 0     ? y
                         : rotation == 90  ? p->height - 1 - x
                         : rotation == 180 ? p->height - 1 - y
                                           : x;
      memcpy(at(&out, x, y), at(p, sx, sy),
             (size_t)p->channels * sizeof(double));
    }
  }
  return out;
}

// Scaled, then turned to a size.
static picture fitted(const picture* p, int32_t width, int32_t height,
                      int32_t rotation) {
  const bool sideways = rotation % 180 != 0;
  picture s = scaled(p, sideways ? height : width, sideways ? width : height);
  picture t = turned(&s, rotation);
  free(s.values);
  return t;
}

// A frame, each plane in memory of its own of just the size it needs.

typedef struct source {
  zxc_frame frame;
  uint8_t* memory[3];
  picture luma;    // Or the four channels of RGB, in the order of red first.
  picture chroma;  // U, V.
} source;

static unsigned noise_state = 1;

static uint8_t noise(void) {
  noise_state = noise_state * 1103515245 + 12345;
  return (uint8_t)(noise_state >> 16);
}

static uint8_t* plane(zxc_plane* p, int32_t width, int32_t height,
                      int32_t row_stride, int32_t pixel_stride, int32_t last) {
  const size_t size =
      (size_t)(height - 1) * (size_t)row_stride +
      (size_t)(width - 1) * (size_t)pixel_stride + (size_t)last;
  uint8_t* memory = malloc(size);
  for (size_t i = 0; i < size; i++) memory[i] = noise();
  *p = (zxc_plane){memory, width, height, row_stride, pixel_stride};
  return memory;
}

static uint8_t value(const zxc_plane* p, int32_t x, int32_t y) {
  return p->data[y * p->row_stride + x * p->pixel_stride];
}

static source source_create(int32_t format, int32_t width, int32_t height,
                            int32_t gap) {
  source s;
  memset(&s, 0, sizeof s);
  zxc_frame* f = &s.frame;
  const int32_t half_width = (width + 1) / 2;
  const int32_t half_height = (height + 1) / 2;
  f->struct_size = sizeof *f;
  f->format = format;
  f->width = width;
  f->height = height;
  f->color_matrix = ZXC_MATRIX_BT601;
  f->full_range = 1;
  f->time_ns = 5;
  f->sequence = 6;
  const bool rgb = format == ZXC_FORMAT_RGBA || format == ZXC_FORMAT_BGRA;
  f->plane_count = rgb || format == ZXC_FORMAT_GRAY ? 1 : 3;
  if (rgb) {
    s.memory[0] = plane(&f->planes[0], width, height, 4 * width + gap, 4, 4);
  } else {
    s.memory[0] = plane(&f->planes[0], width, height, width + gap, 1, 1);
  }
  zxc_plane* u = &f->planes[1];
  zxc_plane* v = &f->planes[2];
  switch (format) {
    case ZXC_FORMAT_NV12:
    case ZXC_FORMAT_NV21:
      s.memory[1] =
          plane(u, half_width, half_height, 2 * half_width + gap, 2, 2);
      *v = *u;
      if (format == ZXC_FORMAT_NV12) v->data++;
      if (format == ZXC_FORMAT_NV21) u->data++;
      break;
    case ZXC_FORMAT_I420:
      s.memory[1] = plane(u, half_width, half_height, half_width + gap, 1, 1);
      s.memory[2] = plane(v, half_width, half_height, half_width + gap, 1, 1);
      break;
    case ZXC_FORMAT_YUV420:
      s.memory[1] =
          plane(u, half_width, half_height, 2 * half_width + gap, 2, 1);
      s.memory[2] =
          plane(v, half_width, half_height, 3 * half_width + gap, 3, 1);
      break;
  }
  s.luma = picture_create(width, height, rgb ? 4 : 1);
  for (int32_t y = 0; y < height; y++) {
    for (int32_t x = 0; x < width; x++) {
      if (!rgb) {
        at(&s.luma, x, y)[0] = value(&f->planes[0], x, y);
        continue;
      }
      const uint8_t* p =
          &f->planes[0].data[y * f->planes[0].row_stride + 4 * x];
      const int32_t red = format == ZXC_FORMAT_RGBA ? 0 : 2;
      at(&s.luma, x, y)[0] = p[red];
      at(&s.luma, x, y)[1] = p[1];
      at(&s.luma, x, y)[2] = p[2 - red];
      at(&s.luma, x, y)[3] = p[3];
    }
  }
  if (f->plane_count == 3) {
    s.chroma = picture_create(half_width, half_height, 2);
    for (int32_t y = 0; y < half_height; y++) {
      for (int32_t x = 0; x < half_width; x++) {
        at(&s.chroma, x, y)[0] = value(u, x, y);
        at(&s.chroma, x, y)[1] = value(v, x, y);
      }
    }
  }
  return s;
}

static void source_free(source* s) {
  for (int32_t i = 0; i < 3; i++) free(s->memory[i]);
  free(s->luma.values);
  free(s->chroma.values);
}

static bool is_rgb(int32_t format) {
  return format == ZXC_FORMAT_RGB || format == ZXC_FORMAT_RGBA ||
         format == ZXC_FORMAT_BGRA;
}

static void weights_of(const zxc_frame* f, double* red, double* blue) {
  *red = f->color_matrix == ZXC_MATRIX_BT709    ? 0.2126
         : f->color_matrix == ZXC_MATRIX_BT2020 ? 0.2627
                                                : 0.299;
  *blue = f->color_matrix == ZXC_MATRIX_BT709    ? 0.0722
          : f->color_matrix == ZXC_MATRIX_BT2020 ? 0.0593
                                                 : 0.114;
}

static double clamp(double v) { return fmin(fmax(v, 0), 255); }

static void to_rgb(const zxc_frame* f, double y, double u, double v,
                   double out[4]) {
  double red, blue;
  weights_of(f, &red, &blue);
  const double green = 1 - red - blue;
  const double light = f->full_range ? y : (y - 16) * 255 / 219;
  const double scale = f->full_range ? 1 : 255.0 / 224;
  const double r = light + 2 * (1 - red) * (v - 128) * scale;
  const double b = light + 2 * (1 - blue) * (u - 128) * scale;
  const double g = (light - red * r - blue * b) / green;
  out[0] = clamp(r);
  out[1] = clamp(g);
  out[2] = clamp(b);
  out[3] = 255;
}

// Of full range, whatever the frame says: that is about its YUV.
static void to_yuv(const zxc_frame* f, const double rgb[3], double out[3]) {
  double red, blue;
  weights_of(f, &red, &blue);
  const double light = red * rgb[0] + (1 - red - blue) * rgb[1] + blue * rgb[2];
  const double u = (rgb[2] - light) / (2 * (1 - blue));
  const double v = (rgb[0] - light) / (2 * (1 - red));
  out[0] = light;
  out[1] = clamp(128 + u);
  out[2] = clamp(128 + v);
}

// Compares, and remembers the largest difference.
static double worst;

static void compare(double expected, uint8_t actual) {
  worst = fmax(worst, fabs(expected - actual));
}

// What the pixels of an image should be: RGBA, or Y and the U and V of the
// pixel's pair.
static void compare_image(const source* s, const zxc_image_options* options,
                          const zxc_result* image) {
  const int32_t rotation = options->upright ? s->frame.rotation : 0;
  const bool sideways = rotation % 180 != 0;
  const int32_t w = image->width;
  const int32_t h = image->height;
  const int32_t half_width = (w + 1) / 2;
  const int32_t half_height = (h + 1) / 2;
  const bool resized = s->frame.width != (sideways ? h : w) ||
                       s->frame.height != (sideways ? w : h);
  const bool to_color = is_rgb(image->format);
  picture luma = fitted(&s->luma, w, h, rotation);
  picture chroma = {0};
  if (s->frame.plane_count == 3) {
    const bool full = to_color && resized;
    chroma = fitted(&s->chroma, full ? w : half_width, full ? h : half_height,
                    rotation);
  }
  for (int32_t y = 0; y < h; y++) {
    for (int32_t x = 0; x < w; x++) {
      const uint8_t* p = image->data + y * image->row_stride;
      double rgb[4];
      if (!to_color) {
        double yuv[3] = {at(&luma, x, y)[0]};
        if (s->luma.channels == 4) to_yuv(&s->frame, at(&luma, x, y), yuv);
        compare(yuv[0], p[x]);
        continue;
      }
      if (s->luma.channels == 4) {
        memcpy(rgb, at(&luma, x, y), sizeof rgb);
      } else {
        const double* uv = chroma.values == NULL ? (const double[]){128, 128}
                           : resized             ? at(&chroma, x, y)
                                                 : at(&chroma, x / 2, y / 2);
        to_rgb(&s->frame, at(&luma, x, y)[0], uv[0], uv[1], rgb);
      }
      const int32_t size = image->format == ZXC_FORMAT_RGB ? 3 : 4;
      const int32_t red = image->format == ZXC_FORMAT_BGRA ? 2 : 0;
      compare(rgb[0], p[x * size + red]);
      compare(rgb[1], p[x * size + 1]);
      compare(rgb[2], p[x * size + 2 - red]);
      if (size == 4) compare(rgb[3], p[x * size + 3]);
    }
  }
  if (image->format == ZXC_FORMAT_NV12 || image->format == ZXC_FORMAT_NV21 ||
      image->format == ZXC_FORMAT_I420) {
    const uint8_t* colors = image->data + w * h;
    for (int32_t y = 0; y < half_height; y++) {
      for (int32_t x = 0; x < half_width; x++) {
        const int32_t i = y * half_width + x;
        double uv[2] = {128, 128};
        if (s->luma.channels == 4) {
          double sum[4] = {0};
          double yuv[3];
          for (int32_t k = 0; k < 4; k++) {
            const int32_t sx = 2 * x + k % 2 < w ? 2 * x + k % 2 : 2 * x;
            const int32_t sy = 2 * y + k / 2 < h ? 2 * y + k / 2 : 2 * y;
            for (int32_t c = 0; c < 4; c++) {
              sum[c] += at(&luma, sx, sy)[c] / 4;
            }
          }
          to_yuv(&s->frame, sum, yuv);
          memcpy(uv, yuv + 1, sizeof uv);
        } else if (chroma.values != NULL) {
          memcpy(uv, at(&chroma, x, y), sizeof uv);
        }
        const bool i420 = image->format == ZXC_FORMAT_I420;
        const int32_t u_at = image->format == ZXC_FORMAT_NV21 ? 1 : 0;
        compare(uv[0], i420 ? colors[i] : colors[2 * i + u_at]);
        compare(uv[1], i420 ? colors[half_width * half_height + i]
                            : colors[2 * i + 1 - u_at]);
      }
    }
  }
  free(luma.values);
  free(chroma.values);
}

static const int32_t sources[] = {
    ZXC_FORMAT_GRAY, ZXC_FORMAT_YUV420, ZXC_FORMAT_NV12, ZXC_FORMAT_NV21,
    ZXC_FORMAT_I420, ZXC_FORMAT_RGBA,   ZXC_FORMAT_BGRA};
static const int32_t targets[] = {
    ZXC_FORMAT_GRAY, ZXC_FORMAT_NV12, ZXC_FORMAT_NV21, ZXC_FORMAT_I420,
    ZXC_FORMAT_RGB,  ZXC_FORMAT_RGBA, ZXC_FORMAT_BGRA};

enum { SOURCES = 7, TARGETS = 7 };

static int64_t size_of(int32_t format, int64_t w, int64_t h) {
  switch (format) {
    case ZXC_FORMAT_GRAY:
      return w * h;
    case ZXC_FORMAT_RGB:
      return 3 * w * h;
    case ZXC_FORMAT_RGBA:
    case ZXC_FORMAT_BGRA:
      return 4 * w * h;
    default:
      return w * h + 2 * ((w + 1) / 2) * ((h + 1) / 2);
  }
}

// Every format to every other, turned and scaled.
static void converts(void) {
  static const struct {
    int32_t width, height, gap;  // Of the frame.
    int32_t to_width, to_height;
  } sizes[] = {
      {64, 48, 0, 0, 0},   {66, 34, 14, 0, 0},  {35, 21, 5, 0, 0},
      {64, 48, 0, 32, 24}, {64, 48, 3, 23, 31}, {64, 48, 0, 100, 90},
      {34, 22, 2, 70, 11}, {34, 22, 2, 1, 1},   {1, 1, 0, 5, 3},
      {2, 2, 0, 0, 0},     {1, 1, 0, 0, 0},     {130, 70, 6, 64, 48},
      {37, 53, 0, 36, 52},
  };
  zxc_converter* converter = zxc_converter_create();
  for (size_t i = 0; i < sizeof sizes / sizeof sizes[0]; i++) {
    for (int32_t f = 0; f < SOURCES; f++) {
      source s = source_create(sources[f], sizes[i].width, sizes[i].height,
                               sizes[i].gap);
      for (int32_t t = 0; t < TARGETS; t++) {
        for (int32_t rotation = 0; rotation < 360; rotation += 90) {
          zxc_image_options options = {
              .format = targets[t],
              .width = sizes[i].to_width,
              .height = sizes[i].to_height,
              .upright = 1,
          };
          zxc_result image = {0};
          s.frame.rotation = rotation;
          s.frame.color_matrix = 1 + (f + t + rotation / 90) % 3;
          s.frame.full_range = (t + rotation / 90) % 2;
          CHECK(zxc_convert(converter, &s.frame, &options, &image));
          CHECK(image.format == targets[t]);
          CHECK(image.size == size_of(targets[t], image.width, image.height));
          CHECK(image.time_ns == 5 && image.sequence == 6);
          CHECK(image.rotation == rotation);
          // The range is that of the YUV of the frame, if the image has it yet.
          CHECK(image.full_range ==
                (is_rgb(sources[f]) || is_rgb(targets[t])
                     ? 1
                     : s.frame.full_range));
          worst = 0;
          compare_image(&s, &options, &image);
          // Rounded once for the pixel, and once more for a color that is made
          // of scaled values.
          const bool resized = sizes[i].to_width != 0;
          const bool changed =
              is_rgb(sources[f]) != is_rgb(targets[t]) && resized;
          const double limit = !changed             ? (resized ? 0.6 : 0.54)
                               : is_rgb(targets[t]) ? 2.6
                                                    : 1.1;
          if (worst > limit) {
            fprintf(stderr, "%dx%d %d to %dx%d %d, %d: %g\n", sizes[i].width,
                    sizes[i].height, sources[f], image.width, image.height,
                    targets[t], rotation, worst);
            failures++;
          }
          zxc_free(image.data);
        }
      }
      source_free(&s);
    }
  }
  zxc_converter_free(converter);
}

static void turns_only_if_asked(void) {
  zxc_converter* converter = zxc_converter_create();
  source s = source_create(ZXC_FORMAT_NV12, 32, 16, 0);
  zxc_image_options options = {.format = ZXC_FORMAT_RGB};
  zxc_result image = {0};
  s.frame.rotation = 90;
  s.frame.mirrored = 1;
  CHECK(zxc_convert(converter, &s.frame, &options, &image));
  CHECK(image.width == 32 && image.height == 16);
  CHECK(image.rotation == 90 && image.mirrored == 1);
  worst = 0;
  compare_image(&s, &options, &image);
  CHECK(worst < 0.51);
  zxc_free(image.data);
  source_free(&s);
  zxc_converter_free(converter);
}

static void keeps_the_shape(void) {
  static const struct {
    int32_t upright, width, height, to_width, to_height;
  } cases[] = {
      {0, 0, 0, 48, 20},  {1, 0, 0, 20, 48},    {0, 24, 0, 24, 10},
      {0, 0, 10, 24, 10}, {1, 10, 0, 10, 24},   {1, 0, 24, 10, 24},
      {0, 1, 0, 1, 1},    {0, 100, 0, 100, 42},
  };
  zxc_converter* converter = zxc_converter_create();
  source s = source_create(ZXC_FORMAT_GRAY, 48, 20, 0);
  s.frame.rotation = 270;
  for (size_t i = 0; i < sizeof cases / sizeof cases[0]; i++) {
    const zxc_image_options options = {
        .format = ZXC_FORMAT_GRAY,
        .width = cases[i].width,
        .height = cases[i].height,
        .upright = cases[i].upright,
    };
    zxc_result image = {0};
    CHECK(zxc_convert(converter, &s.frame, &options, &image));
    CHECK(image.width == cases[i].to_width);
    CHECK(image.height == cases[i].to_height);
    zxc_free(image.data);
  }
  source_free(&s);
  zxc_converter_free(converter);
}

static void refuses_what_it_cannot_make(void) {
  zxc_converter* converter = zxc_converter_create();
  source s = source_create(ZXC_FORMAT_GRAY, 4, 4, 0);
  zxc_image_options options = {.format = ZXC_FORMAT_RGB};
  zxc_result image;
  options.format = ZXC_FORMAT_YUV420;
  CHECK(!zxc_convert(converter, &s.frame, &options, &image));
  options.format = 0;
  CHECK(!zxc_convert(converter, &s.frame, &options, &image));
  options.format = ZXC_FORMAT_RGB;
  options.width = -1;
  CHECK(!zxc_convert(converter, &s.frame, &options, &image));
  options.width = ZXC_MAX_IMAGE_SIDE + 1;
  options.height = 1;
  CHECK(!zxc_convert(converter, &s.frame, &options, &image));
  options.width = INT32_MAX;
  options.height = 0;
  CHECK(!zxc_convert(converter, &s.frame, &options, &image));
  options.width = 0;
  s.frame.format = 99;
  CHECK(!zxc_convert(converter, &s.frame, &options, &image));
  source_free(&s);
  zxc_converter_free(converter);
}

// A part of a frame, as an image task converts it.
static void converts_a_part(void) {
  zxc_converter* converter = zxc_converter_create();
  source s = source_create(ZXC_FORMAT_NV21, 40, 30, 8);
  const zxc_image_options options = {.format = ZXC_FORMAT_RGBA, .upright = 1};
  zxc_result whole = {0};
  zxc_result part = {0};
  zxc_frame cropped;
  s.frame.rotation = 90;
  CHECK(zxc_frame_crop(&s.frame, 4, 6, 20, 10, &cropped));
  CHECK(zxc_convert(converter, &s.frame, &options, &whole));
  CHECK(zxc_convert(converter, &cropped, &options, &part));
  CHECK(part.width == 10 && part.height == 20);
  for (int32_t y = 0; y < 20; y++) {
    // Turned by 90: the rows from 6 to 16 become columns from the right.
    CHECK(memcmp(part.data + y * part.row_stride,
                 whole.data + (4 + y) * whole.row_stride + (30 - 16) * 4,
                 40) == 0);
  }
  zxc_free(whole.data);
  zxc_free(part.data);
  source_free(&s);
  zxc_converter_free(converter);
}

// The vector code of the processor gives the same bytes as the plain one.
static void vectors_change_nothing(void) {
  static const struct {
    int32_t width, height, gap, to_width, to_height;
  } sizes[] = {
      {64, 48, 0, 0, 0},  {66, 34, 14, 0, 0}, {35, 21, 5, 0, 0},
      {37, 53, 0, 0, 0},  {130, 70, 6, 0, 0}, {17, 9, 3, 0, 0},
      {8, 8, 0, 0, 0},    {16, 16, 0, 0, 0},  {24, 40, 1, 0, 0},
      {1, 1, 0, 0, 0},    {2, 2, 0, 0, 0},    {64, 48, 3, 23, 31},
      {130, 70, 6, 64, 48}, {34, 22, 2, 70, 11},
  };
  zxc_converter* converter = zxc_converter_create();
  for (size_t i = 0; i < sizeof sizes / sizeof sizes[0]; i++) {
    for (int32_t f = 0; f < SOURCES; f++) {
      source s = source_create(sources[f], sizes[i].width, sizes[i].height,
                               sizes[i].gap);
      for (int32_t t = 0; t < TARGETS; t++) {
        for (int32_t rotation = 0; rotation < 360; rotation += 90) {
          for (int32_t upright = 0; upright < 2; upright++) {
            const zxc_image_options options = {
                .format = targets[t],
                .width = sizes[i].to_width,
                .height = sizes[i].to_height,
                .upright = upright,
            };
            zxc_result fast = {0}, plain = {0};
            s.frame.rotation = rotation;
            s.frame.color_matrix = 1 + (f + t + rotation / 90) % 3;
            s.frame.full_range = (t + rotation / 90) % 2;
            zxc_image_simd = true;
            CHECK(zxc_convert(converter, &s.frame, &options, &fast));
            zxc_image_simd = false;
            CHECK(zxc_convert(converter, &s.frame, &options, &plain));
            zxc_image_simd = true;
            CHECK(fast.size == plain.size && fast.width == plain.width &&
                  fast.height == plain.height);
            if (fast.size == plain.size &&
                memcmp(fast.data, plain.data, (size_t)fast.size) != 0) {
              fprintf(stderr, "vectors differ: %dx%d %d to %d, %d, upright %d\n",
                      sizes[i].width, sizes[i].height, sources[f], targets[t],
                      rotation, upright);
              failures++;
            }
            zxc_free(fast.data);
            zxc_free(plain.data);
          }
        }
      }
      source_free(&s);
    }
  }
  zxc_converter_free(converter);
}

int main(void) {
  vectors_change_nothing();
  converts();
  turns_only_if_asked();
  keeps_the_shape();
  refuses_what_it_cannot_make();
  converts_a_part();
  return finish();
}
