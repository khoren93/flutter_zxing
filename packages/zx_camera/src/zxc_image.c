/*
 * Images: frames converted to another format, scaled and turned.
 *
 * A frame is scaled first, as that leaves the least to do, then turned, then
 * converted to the format, a row at a time. Steps that change nothing are left
 * out; the last one writes to the image.
 *
 * The loops over pixels are written for the compiler to vectorize. On arm64,
 * turning and YUV to RGB also have NEON code, which gives the same bytes.
 */
#include <stdlib.h>

#include "zxc_internal.h"

#if defined(__aarch64__) && defined(__ARM_NEON)
#include <arm_neon.h>
#define ZXC_NEON 1
#else
#define ZXC_NEON 0
#endif

bool zxc_image_simd = true;

/* A channel of pixels, or several that are interleaved. */
typedef struct raster {
  const uint8_t* data;
  int32_t width;
  int32_t height;
  ptrdiff_t stride; /* Bytes from a row to the next. */
  int32_t step;     /* Bytes from a pixel to the next. */
  int32_t channels; /* Bytes of a pixel that count: 1, 2 or 4. */
} raster;

/* Memory that is kept from one conversion to the next. */
enum {
  LUMA_SCALED,
  LUMA_TURNED,
  U_SCALED,
  U_TURNED,
  V_SCALED,
  V_TURNED,
  FILTERS,
  SUMS,
  ROWS,
  BUFFER_COUNT
};

struct zxc_converter {
  struct {
    void* data;
    size_t size;
  } buffers[BUFFER_COUNT];
};

/* NULL if out of memory. */
static void* buffer(zxc_converter* converter, int which, size_t size) {
  void* data = converter->buffers[which].data;
  if (converter->buffers[which].size >= size) return data;
  free(data);
  data = malloc(size);
  converter->buffers[which].data = data;
  converter->buffers[which].size = data == NULL ? 0 : size;
  return data;
}

static const uint8_t* row_of(const raster* r, int32_t y) {
  return r->data + y * r->stride;
}

/* Scaling: each pixel is a weighted sum of some of the source, first of rows,
 * then in a row. */

enum { WEIGHT_BITS = 14, WEIGHT_ONE = 1 << WEIGHT_BITS };

/* The pixels of the source that make up each pixel, along one axis. */
typedef struct filter {
  int32_t taps;      /* The most pixels of the source for one. */
  int32_t* starts;   /* The first of them. */
  int32_t* counts;   /* How many. */
  uint16_t* weights; /* `taps` for each; together WEIGHT_ONE. */
} filter;

static int32_t filter_taps(int32_t from, int32_t to) {
  return from > to ? (from + to - 1) / to + 1 : 2;
}

static size_t filter_size(int32_t from, int32_t to) {
  const size_t size =
      (size_t)to *
      (2 * sizeof(int32_t) + (size_t)filter_taps(from, to) * sizeof(uint16_t));
  return (size + 3) / 4 * 4; /* Another one follows. */
}

/* Smaller: the average of the area each pixel covers. */
static void make_area_filter(filter* f, int32_t from, int32_t to) {
  int32_t i;
  for (i = 0; i < to; i++) {
    /* In units of 1 / `to` of a source pixel. */
    const int64_t begin = (int64_t)i * from;
    const int64_t end = begin + from;
    int32_t source = (int32_t)(begin / to);
    int64_t covered = 0;
    int32_t given = 0;
    int32_t count = 0;
    f->starts[i] = source;
    while (covered < from) {
      const int64_t right = (int64_t)(source + 1) * to;
      const int64_t next = (right < end ? right : end) - begin;
      const int32_t total = (int32_t)((next * WEIGHT_ONE + from / 2) / from);
      f->weights[i * f->taps + count] = (uint16_t)(total - given);
      given = total;
      covered = next;
      count++;
      source++;
    }
    f->counts[i] = count;
  }
}

/* Larger: between the two nearest pixels. */
static void make_linear_filter(filter* f, int32_t from, int32_t to) {
  int32_t i;
  for (i = 0; i < to; i++) {
    /* Where the center of the pixel is, in units of 1 / (2 * to) of a source
     * pixel, from the center of the first. */
    const int64_t unit = 2 * (int64_t)to;
    const int64_t center = (2 * (int64_t)i + 1) * from - to;
    int64_t source = center < 0 ? 0 : center / unit;
    int64_t part = center < 0 ? 0 : center % unit;
    uint16_t* weights = f->weights + i * f->taps;
    if (source + 1 >= from) {
      source = from - 1;
      part = 0;
    }
    weights[1] = (uint16_t)((part * WEIGHT_ONE + to) / unit);
    weights[0] = (uint16_t)(WEIGHT_ONE - weights[1]);
    f->starts[i] = (int32_t)source;
    f->counts[i] = weights[1] == 0 ? 1 : 2;
  }
}

static filter make_filter(void* memory, int32_t from, int32_t to) {
  filter f;
  f.taps = filter_taps(from, to);
  f.starts = memory;
  f.counts = f.starts + to;
  f.weights = (uint16_t*)(f.counts + to);
  if (from > to) {
    make_area_filter(&f, from, to);
  } else {
    make_linear_filter(&f, from, to);
  }
  return f;
}

/* The weighted sum of rows, in 16 bits, so that the one along the row has room
 * in 32. */
static void sum_rows(const raster* from, const filter* f, int32_t y,
                     uint32_t* restrict wide, uint16_t* restrict sums,
                     int32_t width) {
  const int32_t count = f->counts[y];
  const uint16_t* weights = f->weights + y * f->taps;
  const uint8_t* a = row_of(from, f->starts[y]);
  int32_t k, x;
  if (count == 1) {
    for (x = 0; x < width; x++) sums[x] = (uint16_t)(a[x] << 8);
  } else if (count == 2) {
    const uint8_t* b = a + from->stride;
    const uint32_t wa = weights[0], wb = weights[1];
    for (x = 0; x < width; x++) {
      sums[x] = (uint16_t)((a[x] * wa + b[x] * wb + 32) >> 6);
    }
  } else if (count == 3) {
    const uint8_t* b = a + from->stride;
    const uint8_t* c = b + from->stride;
    const uint32_t wa = weights[0], wb = weights[1], wc = weights[2];
    for (x = 0; x < width; x++) {
      sums[x] = (uint16_t)((a[x] * wa + b[x] * wb + c[x] * wc + 32) >> 6);
    }
  } else {
    memset(wide, 0, (size_t)width * sizeof *wide);
    for (k = 0; k < count; k++) {
      const uint8_t* row = a + k * from->stride;
      const uint32_t weight = weights[k];
      for (x = 0; x < width; x++) wide[x] += row[x] * weight;
    }
    for (x = 0; x < width; x++) sums[x] = (uint16_t)((wide[x] + 32) >> 6);
  }
}

static inline uint8_t rounded(uint32_t sum) {
  return (uint8_t)((sum + (1u << 21)) >> 22);
}

static inline void sum_columns(const uint16_t* restrict sums, const filter* f,
                               uint8_t* restrict out, int32_t width,
                               int32_t step, int32_t channels) {
  int32_t x, c, k;
  for (x = 0; x < width; x++) {
    const uint16_t* weights = f->weights + x * f->taps;
    const uint16_t* first = sums + (ptrdiff_t)f->starts[x] * step;
    for (c = 0; c < channels; c++) {
      uint32_t sum = 0;
      if (f->taps == 2) {
        sum = (uint32_t)first[c] * weights[0];
        /* There may be no second one, where the row ends. */
        if (f->counts[x] == 2) sum += (uint32_t)first[step + c] * weights[1];
      } else {
        for (k = 0; k < f->counts[x]; k++) {
          sum += (uint32_t)first[k * step + c] * weights[k];
        }
      }
      *out++ = rounded(sum);
    }
  }
}

/* Every two pixels become one. */
static inline void halve_columns(const uint16_t* restrict sums,
                                 uint8_t* restrict out, int32_t width,
                                 int32_t channels) {
  int32_t x, c;
  for (x = 0; x < width; x++) {
    for (c = 0; c < channels; c++) {
      const uint32_t sum = (uint32_t)sums[(2 * x) * channels + c] +
                           sums[(2 * x + 1) * channels + c];
      out[x * channels + c] = (uint8_t)((sum + 256) >> 9);
    }
  }
}

static void scale_row(const uint16_t* sums, const filter* f, uint8_t* out,
                      const raster* from, int32_t width) {
  if (from->width == 2 * width && from->step == from->channels) {
    if (from->channels == 1) {
      halve_columns(sums, out, width, 1);
    } else if (from->channels == 2) {
      halve_columns(sums, out, width, 2);
    } else {
      halve_columns(sums, out, width, 4);
    }
  } else if (from->channels == 1) {
    sum_columns(sums, f, out, width, from->step, 1);
  } else if (from->channels == 2) {
    sum_columns(sums, f, out, width, 2, 2);
  } else {
    sum_columns(sums, f, out, width, 4, 4);
  }
}

/* To `out`, or to a buffer if that is NULL. `data` is NULL if out of memory. */
static raster scale(zxc_converter* converter, int which, raster from,
                    int32_t width, int32_t height, uint8_t* out) {
  const raster none = {0};
  const size_t stride = (size_t)width * (size_t)from.channels;
  const size_t columns_size = filter_size(from.width, width);
  const int32_t count = (from.width - 1) * from.step + from.channels;
  raster to = {out,           width,        height, (ptrdiff_t)stride,
               from.channels, from.channels};
  uint8_t* filters = buffer(converter, FILTERS,
                            columns_size + filter_size(from.height, height));
  uint32_t* wide = buffer(converter, SUMS,
                          (size_t)count * (sizeof *wide + sizeof(uint16_t)));
  uint16_t* sums;
  filter columns, rows;
  int32_t y;
  if (out == NULL) out = buffer(converter, which, stride * (size_t)height);
  if (filters == NULL || wide == NULL || out == NULL) return none;
  to.data = out;
  sums = (uint16_t*)(wide + count);
  columns = make_filter(filters, from.width, width);
  rows = make_filter(filters + columns_size, from.height, height);
  for (y = 0; y < height; y++) {
    sum_rows(&from, &rows, y, wide, sums, count);
    scale_row(sums, &columns, out + (size_t)y * stride, &from, width);
  }
  return to;
}

/* Turning. */

/* Copies a block of pixels to rows that run along `dx`, `dy` of the source. */
static inline void turn_block(const uint8_t* restrict from, ptrdiff_t dx,
                              ptrdiff_t dy, uint8_t* restrict to,
                              ptrdiff_t stride, int32_t width, int32_t height,
                              int32_t channels) {
  int32_t x, y;
  for (y = 0; y < height; y++) {
    const uint8_t* pixel = from + y * dy;
    uint8_t* out = to + y * stride;
    for (x = 0; x < width; x++) {
      memcpy(out + (ptrdiff_t)x * channels, pixel + x * dx, (size_t)channels);
    }
  }
}

#if ZXC_NEON

/* Rows become columns. */
static inline void transpose_8x8(uint8x8_t r[8]) {
  const uint16x4_t a0 = vreinterpret_u16_u8(vtrn1_u8(r[0], r[1]));
  const uint16x4_t a1 = vreinterpret_u16_u8(vtrn2_u8(r[0], r[1]));
  const uint16x4_t a2 = vreinterpret_u16_u8(vtrn1_u8(r[2], r[3]));
  const uint16x4_t a3 = vreinterpret_u16_u8(vtrn2_u8(r[2], r[3]));
  const uint16x4_t a4 = vreinterpret_u16_u8(vtrn1_u8(r[4], r[5]));
  const uint16x4_t a5 = vreinterpret_u16_u8(vtrn2_u8(r[4], r[5]));
  const uint16x4_t a6 = vreinterpret_u16_u8(vtrn1_u8(r[6], r[7]));
  const uint16x4_t a7 = vreinterpret_u16_u8(vtrn2_u8(r[6], r[7]));
  const uint32x2_t b0 = vreinterpret_u32_u16(vtrn1_u16(a0, a2));
  const uint32x2_t b2 = vreinterpret_u32_u16(vtrn2_u16(a0, a2));
  const uint32x2_t b1 = vreinterpret_u32_u16(vtrn1_u16(a1, a3));
  const uint32x2_t b3 = vreinterpret_u32_u16(vtrn2_u16(a1, a3));
  const uint32x2_t b4 = vreinterpret_u32_u16(vtrn1_u16(a4, a6));
  const uint32x2_t b6 = vreinterpret_u32_u16(vtrn2_u16(a4, a6));
  const uint32x2_t b5 = vreinterpret_u32_u16(vtrn1_u16(a5, a7));
  const uint32x2_t b7 = vreinterpret_u32_u16(vtrn2_u16(a5, a7));
  r[0] = vreinterpret_u8_u32(vtrn1_u32(b0, b4));
  r[4] = vreinterpret_u8_u32(vtrn2_u32(b0, b4));
  r[1] = vreinterpret_u8_u32(vtrn1_u32(b1, b5));
  r[5] = vreinterpret_u8_u32(vtrn2_u32(b1, b5));
  r[2] = vreinterpret_u8_u32(vtrn1_u32(b2, b6));
  r[6] = vreinterpret_u8_u32(vtrn2_u32(b2, b6));
  r[3] = vreinterpret_u8_u32(vtrn1_u32(b3, b7));
  r[7] = vreinterpret_u8_u32(vtrn2_u32(b3, b7));
}

/* The same, of pixels of two bytes. */
static inline void transpose_8x8_wide(uint16x8_t r[8]) {
  const uint32x4_t a0 = vreinterpretq_u32_u16(vtrn1q_u16(r[0], r[1]));
  const uint32x4_t a1 = vreinterpretq_u32_u16(vtrn2q_u16(r[0], r[1]));
  const uint32x4_t a2 = vreinterpretq_u32_u16(vtrn1q_u16(r[2], r[3]));
  const uint32x4_t a3 = vreinterpretq_u32_u16(vtrn2q_u16(r[2], r[3]));
  const uint32x4_t a4 = vreinterpretq_u32_u16(vtrn1q_u16(r[4], r[5]));
  const uint32x4_t a5 = vreinterpretq_u32_u16(vtrn2q_u16(r[4], r[5]));
  const uint32x4_t a6 = vreinterpretq_u32_u16(vtrn1q_u16(r[6], r[7]));
  const uint32x4_t a7 = vreinterpretq_u32_u16(vtrn2q_u16(r[6], r[7]));
  const uint64x2_t b0 = vreinterpretq_u64_u32(vtrn1q_u32(a0, a2));
  const uint64x2_t b2 = vreinterpretq_u64_u32(vtrn2q_u32(a0, a2));
  const uint64x2_t b1 = vreinterpretq_u64_u32(vtrn1q_u32(a1, a3));
  const uint64x2_t b3 = vreinterpretq_u64_u32(vtrn2q_u32(a1, a3));
  const uint64x2_t b4 = vreinterpretq_u64_u32(vtrn1q_u32(a4, a6));
  const uint64x2_t b6 = vreinterpretq_u64_u32(vtrn2q_u32(a4, a6));
  const uint64x2_t b5 = vreinterpretq_u64_u32(vtrn1q_u32(a5, a7));
  const uint64x2_t b7 = vreinterpretq_u64_u32(vtrn2q_u32(a5, a7));
  r[0] = vreinterpretq_u16_u64(vtrn1q_u64(b0, b4));
  r[4] = vreinterpretq_u16_u64(vtrn2q_u64(b0, b4));
  r[1] = vreinterpretq_u16_u64(vtrn1q_u64(b1, b5));
  r[5] = vreinterpretq_u16_u64(vtrn2q_u64(b1, b5));
  r[2] = vreinterpretq_u16_u64(vtrn1q_u64(b2, b6));
  r[6] = vreinterpretq_u16_u64(vtrn2q_u64(b2, b6));
  r[3] = vreinterpretq_u16_u64(vtrn1q_u64(b3, b7));
  r[7] = vreinterpretq_u16_u64(vtrn2q_u64(b3, b7));
}

/* 8 pixels of one or two bytes that lie `apart` from each other, which is
 * their size or minus it. */
static inline uint8x8_t load_8(const uint8_t* first, ptrdiff_t apart) {
  return apart > 0 ? vld1_u8(first) : vrev64_u8(vld1_u8(first - 7));
}

static inline uint16x8_t load_8_wide(const uint8_t* first, ptrdiff_t apart) {
  uint16x8_t v;
  if (apart > 0) return vreinterpretq_u16_u8(vld1q_u8(first));
  v = vrev64q_u16(vreinterpretq_u16_u8(vld1q_u8(first - 14)));
  return vextq_u16(v, v, 4);
}

/* An 8 by 8 block of turn_block. */
static inline void turn_8x8(const uint8_t* from, ptrdiff_t dx, ptrdiff_t dy,
                            uint8_t* to, ptrdiff_t stride, int32_t channels) {
  int i;
  if (channels == 1) {
    uint8x8_t r[8];
    if (dy == 1 || dy == -1) {
      /* Columns of the block are rows of the source. */
      for (i = 0; i < 8; i++) r[i] = load_8(from + i * dx, dy);
      transpose_8x8(r);
    } else {
      for (i = 0; i < 8; i++) r[i] = load_8(from + i * dy, dx);
    }
    for (i = 0; i < 8; i++) vst1_u8(to + i * stride, r[i]);
  } else {
    uint16x8_t r[8];
    if (dy == 2 || dy == -2) {
      for (i = 0; i < 8; i++) r[i] = load_8_wide(from + i * dx, dy);
      transpose_8x8_wide(r);
    } else {
      for (i = 0; i < 8; i++) r[i] = load_8_wide(from + i * dy, dx);
    }
    for (i = 0; i < 8; i++) vst1q_u8(to + i * stride, vreinterpretq_u8_u16(r[i]));
  }
}

/* turn_block of pixels of one or two bytes, where those of a row or a column
 * of the source are next to each other. False if they are not. */
static bool turn_block_neon(const uint8_t* from, ptrdiff_t dx, ptrdiff_t dy,
                            uint8_t* to, ptrdiff_t stride, int32_t width,
                            int32_t height, int32_t channels) {
  const int32_t whole_width = width / 8 * 8;
  const int32_t whole_height = height / 8 * 8;
  int32_t x, y;
  if ((channels != 1 && channels != 2) ||
      (dx != channels && dx != -channels && dy != channels &&
       dy != -channels)) {
    return false;
  }
  for (y = 0; y < whole_height; y += 8) {
    for (x = 0; x < whole_width; x += 8) {
      turn_8x8(from + x * dx + y * dy, dx, dy,
               to + y * stride + (ptrdiff_t)x * channels, stride, channels);
    }
  }
  /* The rest, a pixel at a time. */
  if (whole_width < width) {
    turn_block(from + whole_width * dx, dx, dy,
               to + (ptrdiff_t)whole_width * channels, stride,
               width - whole_width, height, channels);
  }
  if (whole_height < height) {
    turn_block(from + whole_height * dy, dx, dy, to + whole_height * stride,
               stride, whole_width, height - whole_height, channels);
  }
  return true;
}

#endif

/* Clockwise by 90, 180 or 270, to `out`, or to a buffer if that is NULL. */
static raster turn(zxc_converter* converter, int which, raster from,
                   int32_t rotation, uint8_t* out) {
  enum { BLOCK = 32 };
  const raster none = {0};
  const bool upright = rotation == 180;
  const int32_t width = upright ? from.width : from.height;
  const int32_t height = upright ? from.height : from.width;
  const ptrdiff_t stride = (ptrdiff_t)width * from.channels;
  const uint8_t* last_column =
      from.data + (ptrdiff_t)(from.width - 1) * from.step;
  const ptrdiff_t last_row = (ptrdiff_t)(from.height - 1) * from.stride;
  const uint8_t* first; /* The pixel that becomes the top left one. */
  ptrdiff_t dx, dy;     /* From there to the next in a row, and in a column. */
  raster to = {out, width, height, stride, from.channels, from.channels};
  int32_t x, y;
  if (rotation == 90) {
    first = from.data + last_row, dx = -from.stride, dy = from.step;
  } else if (upright) {
    first = last_column + last_row, dx = -from.step, dy = -from.stride;
  } else {
    first = last_column, dx = from.stride, dy = -from.step;
  }
  if (out == NULL) {
    out = buffer(converter, which, (size_t)stride * (size_t)height);
  }
  if (out == NULL) return none;
  to.data = out;
  for (y = 0; y < height; y += BLOCK) {
    const int32_t h = height - y < BLOCK ? height - y : BLOCK;
    for (x = 0; x < width; x += BLOCK) {
      const int32_t w = width - x < BLOCK ? width - x : BLOCK;
      const uint8_t* source = first + x * dx + y * dy;
      uint8_t* target = out + y * stride + (ptrdiff_t)x * from.channels;
#if ZXC_NEON
      if (zxc_image_simd && from.step == from.channels &&
          turn_block_neon(source, dx, dy, target, stride, w, h,
                          from.channels)) {
        continue;
      }
#endif
      switch (from.channels) {
        case 1:
          turn_block(source, dx, dy, target, stride, w, h, 1);
          break;
        case 2:
          turn_block(source, dx, dy, target, stride, w, h, 2);
          break;
        default:
          turn_block(source, dx, dy, target, stride, w, h, 4);
          break;
      }
    }
  }
  return to;
}

/* What to make of a frame. */
typedef struct job {
  zxc_converter* converter;
  const zxc_frame* frame;
  int32_t rotation;
  int32_t format;
  int32_t width; /* Of the image. */
  int32_t height;
  uint8_t* out;
  int32_t row_stride;
} job;

/* Scales and turns, to `out` if that is not NULL and anything is to be done.
 * The size is that of the result. */
static raster fit(const job* j, int scaled, int turned, raster from,
                  int32_t width, int32_t height, uint8_t* out) {
  const bool sideways = j->rotation % 180 != 0;
  const int32_t w = sideways ? height : width;
  const int32_t h = sideways ? width : height;
  raster r = from;
  if (w != r.width || h != r.height) {
    r = scale(j->converter, scaled, r, w, h, j->rotation == 0 ? out : NULL);
  }
  if (j->rotation != 0 && r.data != NULL) {
    r = turn(j->converter, turned, r, j->rotation, out);
  }
  return r;
}

static void copy_rows(const raster* from, uint8_t* out, ptrdiff_t stride) {
  int32_t x, y;
  for (y = 0; y < from->height; y++, out += stride) {
    const uint8_t* row = row_of(from, y);
    if (from->step == 1) {
      memcpy(out, row, (size_t)from->width);
    } else {
      for (x = 0; x < from->width; x++) out[x] = row[(ptrdiff_t)x * from->step];
    }
  }
}

/* The colors of YUV frames: one raster of U and V, or one of each. */
typedef struct chroma {
  bool gray; /* None. */
  bool interleaved;
  raster u; /* Of both, if they are interleaved. */
  raster v;
  int32_t u_at; /* Where U is in an interleaved pixel, and V. */
  int32_t v_at;
} chroma;

static raster raster_of(const zxc_plane* plane) {
  const raster r = {plane->data,       plane->width,        plane->height,
                    plane->row_stride, plane->pixel_stride, 1};
  return r;
}

static chroma chroma_of(const zxc_frame* frame) {
  chroma c = {0};
  ptrdiff_t apart;
  c.gray = frame->format == ZXC_FORMAT_GRAY;
  if (c.gray) return c;
  apart = frame->planes[2].data - frame->planes[1].data;
  c.u = raster_of(&frame->planes[1]);
  c.v = raster_of(&frame->planes[2]);
  c.interleaved = c.u.step == 2 && c.v.step == 2 && c.u.stride == c.v.stride &&
                  (apart == 1 || apart == -1);
  if (c.interleaved) {
    c.u_at = apart > 0 ? 0 : 1;
    c.v_at = 1 - c.u_at;
    c.u.data -= c.u_at;
    c.u.channels = 2;
  }
  return c;
}

static bool fit_chroma(const job* j, chroma* c, int32_t width, int32_t height) {
  if (c->gray) return true;
  c->u = fit(j, U_SCALED, U_TURNED, c->u, width, height, NULL);
  if (c->interleaved) return c->u.data != NULL;
  c->v = fit(j, V_SCALED, V_TURNED, c->v, width, height, NULL);
  return c->u.data != NULL && c->v.data != NULL;
}

/* The channel of a row: where its first value is, and how far apart they are.
 */
typedef struct channel {
  const uint8_t* first;
  int32_t step;
} channel;

static channel u_of(const chroma* c, int32_t y) {
  const channel u = {row_of(&c->u, y) + c->u_at, c->u.step};
  return u;
}

static channel v_of(const chroma* c, int32_t y) {
  channel v = {NULL, 0};
  if (c->interleaved) {
    v.first = row_of(&c->u, y) + c->v_at;
    v.step = c->u.step;
  } else {
    v.first = row_of(&c->v, y);
    v.step = c->v.step;
  }
  return v;
}

/* out[x * step] = the x-th value */
static void spread(channel from, uint8_t* restrict out, int32_t step,
                   int32_t width) {
  int32_t x;
  if (from.step == 2 && step == 2) {
    for (x = 0; x < width; x++) out[2 * x] = from.first[2 * x];
  } else if (from.step == 2 && step == 1) {
    for (x = 0; x < width; x++) out[x] = from.first[2 * x];
  } else if (from.step == 1 && step == 2) {
    for (x = 0; x < width; x++) out[2 * x] = from.first[x];
  } else if (from.step == 1 && step == 1) {
    memcpy(out, from.first, (size_t)width);
  } else {
    for (x = 0; x < width; x++) {
      out[(ptrdiff_t)x * step] = from.first[(ptrdiff_t)x * from.step];
    }
  }
}

/* Where the planes of a YUV image go. */
typedef struct yuv_planes {
  uint8_t* u;
  uint8_t* v;
  int32_t step;
  int32_t stride;
  int32_t width;
  int32_t height;
} yuv_planes;

static yuv_planes yuv_planes_of(const job* j) {
  yuv_planes p;
  uint8_t* first = j->out + (size_t)j->width * (size_t)j->height;
  p.width = (j->width + 1) / 2;
  p.height = (j->height + 1) / 2;
  p.step = j->format == ZXC_FORMAT_I420 ? 1 : 2;
  p.stride = p.width * p.step;
  p.u = first;
  if (j->format == ZXC_FORMAT_I420) {
    p.v = first + (size_t)p.stride * (size_t)p.height;
  } else {
    p.v = first + 1;
  }
  if (j->format == ZXC_FORMAT_NV21) {
    p.u = first + 1;
    p.v = first;
  }
  return p;
}

static bool yuv_to_yuv(const job* j) {
  const raster y =
      fit(j, LUMA_SCALED, LUMA_TURNED, raster_of(&j->frame->planes[0]),
          j->width, j->height, j->out);
  chroma c = chroma_of(j->frame);
  yuv_planes p;
  int32_t row;
  if (y.data == NULL) return false;
  if (y.data != j->out) copy_rows(&y, j->out, j->row_stride);
  if (j->format == ZXC_FORMAT_GRAY) return true;
  p = yuv_planes_of(j);
  if (c.gray) {
    memset(j->out + (size_t)j->width * (size_t)j->height, 128,
           (size_t)p.width * (size_t)p.height * 2);
    return true;
  }
  if (!fit_chroma(j, &c, p.width, p.height)) return false;
  for (row = 0; row < p.height; row++, p.u += p.stride, p.v += p.stride) {
    spread(u_of(&c, row), p.u, p.step, p.width);
    spread(v_of(&c, row), p.v, p.step, p.width);
  }
  return true;
}

/* Colors, by the weights of red and blue in the brightness. */

typedef struct matrix {
  double red;
  double blue;
} matrix;

static matrix matrix_of(const zxc_frame* frame) {
  const matrix bt601 = {0.299, 0.114};
  const matrix bt709 = {0.2126, 0.0722};
  const matrix bt2020 = {0.2627, 0.0593};
  switch (frame->color_matrix) {
    case ZXC_MATRIX_BT709:
      return bt709;
    case ZXC_MATRIX_BT2020:
      return bt2020;
    default:
      return bt601;
  }
}

static int32_t fixed(double value, int32_t bits) {
  const double scaled = value * (double)(1 << bits);
  return (int32_t)(scaled < 0 ? scaled - 0.5 : scaled + 0.5);
}

/* YUV to RGB, with 13 bits after the point: the largest factor is 2.15. */
typedef struct to_rgb {
  int16_t black;
  int16_t y;
  int16_t red_v;
  int16_t green_u;
  int16_t green_v;
  int16_t blue_u;
} to_rgb;

enum { RGB_BITS = 13 };

static to_rgb to_rgb_of(const zxc_frame* frame) {
  const matrix m = matrix_of(frame);
  const double green = 1 - m.red - m.blue;
  const double y = frame->full_range ? 1 : 255.0 / 219;
  const double uv = frame->full_range ? 1 : 255.0 / 224;
  const double red_v = 2 * (1 - m.red) * uv;
  const double blue_u = 2 * (1 - m.blue) * uv;
  to_rgb t;
  t.black = frame->full_range ? 0 : 16;
  t.y = (int16_t)fixed(y, RGB_BITS);
  t.red_v = (int16_t)fixed(red_v, RGB_BITS);
  t.blue_u = (int16_t)fixed(blue_u, RGB_BITS);
  t.green_u = (int16_t)fixed(-blue_u * m.blue / green, RGB_BITS);
  t.green_v = (int16_t)fixed(-red_v * m.red / green, RGB_BITS);
  return t;
}

static inline uint8_t clamp(int32_t value) {
  return (uint8_t)(value < 0 ? 0 : value > 255 ? 255 : value);
}

static inline void rgb_row(const to_rgb* t, const uint8_t* restrict y,
                           const uint8_t* restrict u, const uint8_t* restrict v,
                           uint8_t* restrict out, int32_t width, int32_t pixel,
                           int32_t red, int32_t blue) {
  const int16_t black = t->black, by_y = t->y, red_v = t->red_v,
                green_u = t->green_u, green_v = t->green_v, blue_u = t->blue_u;
  const int32_t half = 1 << (RGB_BITS - 1);
  int32_t x;
  for (x = 0; x < width; x++) {
    const int16_t light = (int16_t)(y[x] - black);
    const int16_t cb = (int16_t)(u[x] - 128);
    const int16_t cr = (int16_t)(v[x] - 128);
    const int32_t base = light * by_y + half;
    uint8_t* p = out + (ptrdiff_t)x * pixel;
    p[red] = clamp((base + cr * red_v) >> RGB_BITS);
    p[1] = clamp((base + cb * green_u + cr * green_v) >> RGB_BITS);
    p[blue] = clamp((base + cb * blue_u) >> RGB_BITS);
    if (pixel == 4) p[3] = 255;
  }
}

static void yuv_row_to(int32_t format, const to_rgb* t, const uint8_t* y,
                       const uint8_t* u, const uint8_t* v, uint8_t* out,
                       int32_t width) {
  if (format == ZXC_FORMAT_RGBA) {
    rgb_row(t, y, u, v, out, width, 4, 0, 2);
  } else if (format == ZXC_FORMAT_BGRA) {
    rgb_row(t, y, u, v, out, width, 4, 2, 0);
  } else {
    rgb_row(t, y, u, v, out, width, 3, 0, 2);
  }
}

#if ZXC_NEON

/* (base + a * by_a + b * by_b) >> RGB_BITS of 8 pixels, clamped. */
static inline uint8x8_t rgb_channel(int32x4_t low, int32x4_t high,
                                    int16x8_t a, int16_t by_a, int16x8_t b,
                                    int16_t by_b) {
  low = vmlal_n_s16(low, vget_low_s16(a), by_a);
  high = vmlal_high_n_s16(high, a, by_a);
  low = vmlal_n_s16(low, vget_low_s16(b), by_b);
  high = vmlal_high_n_s16(high, b, by_b);
  /* Below 0 becomes 0, above 255 becomes 255, as clamp() does. */
  return vqmovn_u16(vcombine_u16(vqshrun_n_s32(low, RGB_BITS),
                                 vqshrun_n_s32(high, RGB_BITS)));
}

/* rgb_row of 8 pixels. */
static inline void rgb_8(const to_rgb* t, uint8x8_t y, uint8x8_t u,
                         uint8x8_t v, uint8_t* out, int32_t format) {
  const int16x8_t light =
      vsubq_s16(vreinterpretq_s16_u16(vmovl_u8(y)), vdupq_n_s16(t->black));
  const int16x8_t cb =
      vsubq_s16(vreinterpretq_s16_u16(vmovl_u8(u)), vdupq_n_s16(128));
  const int16x8_t cr =
      vsubq_s16(vreinterpretq_s16_u16(vmovl_u8(v)), vdupq_n_s16(128));
  const int32x4_t half = vdupq_n_s32(1 << (RGB_BITS - 1));
  const int32x4_t low = vmlal_n_s16(half, vget_low_s16(light), t->y);
  const int32x4_t high = vmlal_high_n_s16(half, light, t->y);
  const uint8x8_t red = rgb_channel(low, high, cr, t->red_v, cb, 0);
  const uint8x8_t green =
      rgb_channel(low, high, cb, t->green_u, cr, t->green_v);
  const uint8x8_t blue = rgb_channel(low, high, cb, t->blue_u, cr, 0);
  if (format == ZXC_FORMAT_RGB) {
    const uint8x8x3_t p = {{red, green, blue}};
    vst3_u8(out, p);
  } else {
    const bool rgba = format == ZXC_FORMAT_RGBA;
    const uint8x8x4_t p = {
        {rgba ? red : blue, green, rgba ? blue : red, vdup_n_u8(255)}};
    vst4_u8(out, p);
  }
}

/* yuv_row_to: as many pixels as it can 8 at a time, the rest one at a time. */
static void yuv_row_to_neon(int32_t format, const to_rgb* t, const uint8_t* y,
                            const uint8_t* u, const uint8_t* v, uint8_t* out,
                            int32_t width) {
  const int32_t pixel = format == ZXC_FORMAT_RGB ? 3 : 4;
  int32_t x;
  for (x = 0; x + 8 <= width; x += 8) {
    rgb_8(t, vld1_u8(y + x), vld1_u8(u + x), vld1_u8(v + x),
          out + (ptrdiff_t)x * pixel, format);
  }
  if (x < width) {
    yuv_row_to(format, t, y + x, u + x, v + x, out + (ptrdiff_t)x * pixel,
               width - x);
  }
}

/* A row of colors of half the size, U and V next to each other or each in a
 * row of its own. */
typedef struct half_row {
  const uint8_t* pairs; /* If they are next to each other, else NULL. */
  int32_t u_at;
  const uint8_t* u;
  const uint8_t* v;
} half_row;

/* yuv_row_to with colors of half the size, without widening them first. */
static void yuv_half_row_to_neon(int32_t format, const to_rgb* t,
                                 const uint8_t* y, half_row c, uint8_t* out,
                                 int32_t width) {
  const int32_t pixel = format == ZXC_FORMAT_RGB ? 3 : 4;
  uint8_t us[16], vs[16];
  int32_t x, i;
  for (x = 0; x + 16 <= width; x += 16) {
    uint8x8_t u, v;
    uint8x8x2_t wide_u, wide_v;
    if (c.pairs != NULL) {
      const uint8x8x2_t both = vld2_u8(c.pairs + x);
      u = both.val[c.u_at];
      v = both.val[1 - c.u_at];
    } else {
      u = vld1_u8(c.u + x / 2);
      v = vld1_u8(c.v + x / 2);
    }
    wide_u = vzip_u8(u, u);
    wide_v = vzip_u8(v, v);
    rgb_8(t, vld1_u8(y + x), wide_u.val[0], wide_v.val[0],
          out + (ptrdiff_t)x * pixel, format);
    rgb_8(t, vld1_u8(y + x + 8), wide_u.val[1], wide_v.val[1],
          out + (ptrdiff_t)(x + 8) * pixel, format);
  }
  if (x == width) return;
  for (i = 0; x + i < width; i++) {
    const int32_t at = (x + i) / 2;
    us[i] = c.pairs != NULL ? c.pairs[2 * at + c.u_at] : c.u[at];
    vs[i] = c.pairs != NULL ? c.pairs[2 * at + 1 - c.u_at] : c.v[at];
  }
  yuv_row_to(format, t, y + x, us, vs, out + (ptrdiff_t)x * pixel, width - x);
}

#endif

/* out[x] = the value of the pair of pixels that x is one of */
static void widen(channel from, uint8_t* restrict out, int32_t width) {
  const int32_t pairs = width / 2;
  int32_t x;
  if (from.step == 1) {
    for (x = 0; x < pairs; x++) out[2 * x] = out[2 * x + 1] = from.first[x];
  } else {
    for (x = 0; x < pairs; x++) {
      out[2 * x] = out[2 * x + 1] = from.first[(ptrdiff_t)x * from.step];
    }
  }
  if (width % 2 != 0) {
    out[width - 1] = from.first[(ptrdiff_t)pairs * from.step];
  }
}

static bool yuv_to_rgb(const job* j) {
  const to_rgb t = to_rgb_of(j->frame);
  const raster y =
      fit(j, LUMA_SCALED, LUMA_TURNED, raster_of(&j->frame->planes[0]),
          j->width, j->height, NULL);
  chroma c = chroma_of(j->frame);
  const bool sideways = j->rotation % 180 != 0;
  /* Colors that are scaled anyway become as large as the image. */
  const bool scaled = j->frame->width != (sideways ? j->height : j->width) ||
                      j->frame->height != (sideways ? j->width : j->height);
  const int32_t size = j->width;
  uint8_t* rows = buffer(j->converter, ROWS, (size_t)size * 3);
  uint8_t *ys = rows, *us, *vs;
  int32_t row;
  if (y.data == NULL || rows == NULL) return false;
  us = rows + size;
  vs = us + size;
  if (c.gray) {
    memset(us, 128, (size_t)size * 2);
  } else if (!fit_chroma(j, &c, scaled ? j->width : (j->width + 1) / 2,
                         scaled ? j->height : (j->height + 1) / 2)) {
    return false;
  }
#if ZXC_NEON
  /* Colors of half the size, as most cameras give them. */
  if (zxc_image_simd && !c.gray && !scaled && y.step == 1 &&
      (c.interleaved ? c.u.step == 2 : c.u.step == 1 && c.v.step == 1)) {
    for (row = 0; row < j->height; row++) {
      half_row h = {NULL, c.u_at, NULL, NULL};
      if (c.interleaved) {
        h.pairs = row_of(&c.u, row / 2);
      } else {
        h.u = row_of(&c.u, row / 2);
        h.v = row_of(&c.v, row / 2);
      }
      yuv_half_row_to_neon(j->format, &t, row_of(&y, row), h,
                           j->out + (ptrdiff_t)row * j->row_stride, size);
    }
    return true;
  }
#endif
  for (row = 0; row < j->height; row++) {
    const channel light = {row_of(&y, row), y.step};
    if (light.step != 1) spread(light, ys, 1, size);
    if (c.gray) {
      /* Always the same. */
    } else if (scaled) {
      spread(u_of(&c, row), us, 1, size);
      spread(v_of(&c, row), vs, 1, size);
    } else if (row % 2 == 0) {
      widen(u_of(&c, row / 2), us, size);
      widen(v_of(&c, row / 2), vs, size);
    }
#if ZXC_NEON
    if (zxc_image_simd) {
      yuv_row_to_neon(j->format, &t, light.step == 1 ? light.first : ys, us,
                      vs, j->out + (ptrdiff_t)row * j->row_stride, size);
      continue;
    }
#endif
    yuv_row_to(j->format, &t, light.step == 1 ? light.first : ys, us, vs,
               j->out + (ptrdiff_t)row * j->row_stride, size);
  }
  return true;
}

/* RGB to YUV of full range, with 15 bits after the point. */
typedef struct to_yuv {
  int32_t y[3];
  int32_t u[3];
  int32_t v[3];
} to_yuv;

enum { YUV_BITS = 15 };

static to_yuv to_yuv_of(const zxc_frame* frame) {
  const matrix m = matrix_of(frame);
  const double green = 1 - m.red - m.blue;
  const double by_u = 1 / (2 * (1 - m.blue));
  const double by_v = 1 / (2 * (1 - m.red));
  to_yuv t;
  t.y[0] = fixed(m.red, YUV_BITS);
  t.y[2] = fixed(m.blue, YUV_BITS);
  t.y[1] = fixed(1, YUV_BITS) - t.y[0] - t.y[2];
  /* Grays have no color: the factors of U, and of V, add up to 0. */
  t.u[0] = fixed(-m.red * by_u, YUV_BITS);
  t.u[1] = fixed(-green * by_u, YUV_BITS);
  t.u[2] = -t.u[0] - t.u[1];
  t.v[1] = fixed(-green * by_v, YUV_BITS);
  t.v[2] = fixed(-m.blue * by_v, YUV_BITS);
  t.v[0] = -t.v[1] - t.v[2];
  return t;
}

static void luma_row(const to_yuv* t, const uint8_t* restrict from, int32_t red,
                     uint8_t* restrict out, int32_t width) {
  const int32_t half = 1 << (YUV_BITS - 1);
  int32_t x;
  for (x = 0; x < width; x++) {
    const uint8_t* p = from + 4 * (ptrdiff_t)x;
    out[x] = (uint8_t)((p[red] * t->y[0] + p[1] * t->y[1] +
                        p[2 - red] * t->y[2] + half) >>
                       YUV_BITS);
  }
}

/* The colors of two rows, which may be the same one. */
static void chroma_rows(const to_yuv* t, const uint8_t* restrict top,
                        const uint8_t* restrict bottom, int32_t red,
                        uint8_t* restrict u, uint8_t* restrict v, int32_t step,
                        int32_t width) {
  /* Sums of four pixels. */
  const int32_t half = (128 << (YUV_BITS + 2)) + (1 << (YUV_BITS + 1));
  int32_t x;
  for (x = 0; x < width; x += 2) {
    const ptrdiff_t left = 4 * (ptrdiff_t)x;
    const ptrdiff_t right = x + 1 < width ? left + 4 : left;
    int32_t sums[3];
    int32_t i;
    for (i = 0; i < 3; i++) {
      const int32_t at = i == 1 ? 1 : i == 0 ? red : 2 - red;
      sums[i] = top[left + at] + top[right + at] + bottom[left + at] +
                bottom[right + at];
    }
    u[(ptrdiff_t)(x / 2) * step] = clamp(
        (sums[0] * t->u[0] + sums[1] * t->u[1] + sums[2] * t->u[2] + half) >>
        (YUV_BITS + 2));
    v[(ptrdiff_t)(x / 2) * step] = clamp(
        (sums[0] * t->v[0] + sums[1] * t->v[1] + sums[2] * t->v[2] + half) >>
        (YUV_BITS + 2));
  }
}

static void rgb_to_yuv(const job* j, const raster* from, int32_t red) {
  const to_yuv t = to_yuv_of(j->frame);
  yuv_planes p;
  int32_t row;
  for (row = 0; row < j->height; row++) {
    luma_row(&t, row_of(from, row), red,
             j->out + (ptrdiff_t)row * j->row_stride, j->width);
  }
  if (j->format == ZXC_FORMAT_GRAY) return;
  p = yuv_planes_of(j);
  for (row = 0; row < p.height; row++, p.u += p.stride, p.v += p.stride) {
    const int32_t top = 2 * row;
    const int32_t bottom = top + 1 < j->height ? top + 1 : top;
    chroma_rows(&t, row_of(from, top), row_of(from, bottom), red, p.u, p.v,
                p.step, j->width);
  }
}

static void rgb_to_rgb(const job* j, const raster* from, int32_t red) {
  const int32_t pixel = j->format == ZXC_FORMAT_RGB ? 3 : 4;
  const int32_t out_red = j->format == ZXC_FORMAT_BGRA ? 2 : 0;
  int32_t x, row;
  for (row = 0; row < j->height; row++) {
    const uint8_t* in = row_of(from, row);
    uint8_t* out = j->out + (ptrdiff_t)row * j->row_stride;
    if (pixel == 4 && red == out_red) {
      memcpy(out, in, (size_t)j->width * 4);
      continue;
    }
    for (x = 0; x < j->width; x++, in += 4, out += pixel) {
      out[out_red] = in[red];
      out[1] = in[1];
      out[2 - out_red] = in[2 - red];
      if (pixel == 4) out[3] = in[3];
    }
  }
}

static bool is_rgb(int32_t format) {
  return format == ZXC_FORMAT_RGB || format == ZXC_FORMAT_RGBA ||
         format == ZXC_FORMAT_BGRA;
}

static bool from_rgb(const job* j) {
  const int32_t red = j->frame->format == ZXC_FORMAT_BGRA ? 2 : 0;
  raster from = raster_of(&j->frame->planes[0]);
  from.channels = 4;
  from = fit(j, LUMA_SCALED, LUMA_TURNED, from, j->width, j->height, NULL);
  if (from.data == NULL) return false;
  if (is_rgb(j->format)) {
    rgb_to_rgb(j, &from, red);
  } else {
    rgb_to_yuv(j, &from, red);
  }
  return true;
}

/* The side that keeps the shape, when the other is scaled from `from` to `to`.
 */
static int64_t in_shape(int32_t side, int32_t from, int32_t to) {
  const int64_t scaled = ((int64_t)side * to + from / 2) / from;
  return scaled < 1 ? 1 : scaled;
}

/* The size of the image, or false if it has none. */
static bool plan(job* j, const zxc_image_options* options) {
  const bool sideways = j->rotation % 180 != 0;
  const int32_t from_width = sideways ? j->frame->height : j->frame->width;
  const int32_t from_height = sideways ? j->frame->width : j->frame->height;
  int64_t width = options->width;
  int64_t height = options->height;
  if (width < 0 || height < 0) return false;
  if (width == 0 && height == 0) {
    width = from_width;
    height = from_height;
  } else if (width == 0) {
    width = in_shape(from_width, from_height, options->height);
  } else if (height == 0) {
    height = in_shape(from_height, from_width, options->width);
  }
  if (width > ZXC_MAX_IMAGE_SIDE || height > ZXC_MAX_IMAGE_SIDE) return false;
  j->width = (int32_t)width;
  j->height = (int32_t)height;
  return true;
}

/* The bytes of an image, or 0 if there is no such format. */
static size_t image_size(job* j) {
  const size_t pixels = (size_t)j->width * (size_t)j->height;
  const size_t colors =
      (size_t)((j->width + 1) / 2) * (size_t)((j->height + 1) / 2);
  switch (j->format) {
    case ZXC_FORMAT_GRAY:
      j->row_stride = j->width;
      return pixels;
    case ZXC_FORMAT_NV12:
    case ZXC_FORMAT_NV21:
    case ZXC_FORMAT_I420:
      j->row_stride = j->width;
      return pixels + 2 * colors;
    case ZXC_FORMAT_RGB:
      j->row_stride = 3 * j->width;
      return 3 * pixels;
    case ZXC_FORMAT_RGBA:
    case ZXC_FORMAT_BGRA:
      j->row_stride = 4 * j->width;
      return 4 * pixels;
    default:
      return 0;
  }
}

bool zxc_crop(const zxc_frame* frame, int32_t x, int32_t y, int32_t width,
              int32_t height, zxc_frame* out) {
  return zxc_frame_crop(frame, x, y, width, height, out) != 0;
}

zxc_converter* zxc_converter_create(void) {
  return calloc(1, sizeof(zxc_converter));
}

void zxc_converter_free(zxc_converter* converter) {
  int i;
  for (i = 0; i < BUFFER_COUNT; i++) free(converter->buffers[i].data);
  free(converter);
}

bool zxc_convert(zxc_converter* converter, const zxc_frame* frame,
                 const zxc_image_options* options, zxc_result* out) {
  job j = {0};
  size_t size;
  bool done;
  if (!zxc_frame_is_sound(frame)) return false;
  j.converter = converter;
  j.frame = frame;
  j.format = options->format;
  j.rotation = options->upright ? frame->rotation : 0;
  if (!plan(&j, options)) return false;
  size = image_size(&j);
  if (size == 0) return false;
  j.out = zxc_alloc(size);
  if (j.out == NULL) return false;
  if (is_rgb(frame->format)) {
    done = from_rgb(&j);
  } else if (is_rgb(j.format)) {
    done = yuv_to_rgb(&j);
  } else {
    done = yuv_to_yuv(&j);
  }
  if (!done) {
    zxc_free(j.out);
    return false;
  }
  out->data = j.out;
  out->size = (int64_t)size;
  out->time_ns = frame->time_ns;
  out->sequence = frame->sequence;
  out->rotation = frame->rotation;
  out->mirrored = frame->mirrored;
  out->format = j.format;
  out->width = j.width;
  out->height = j.height;
  out->row_stride = j.row_stride;
  out->color_matrix = frame->color_matrix;
  out->full_range =
      is_rgb(frame->format) || is_rgb(j.format) ? 1 : frame->full_range;
  return true;
}

/* The processor of image tasks. */

typedef struct images {
  zxc_processor base; /* First. */
  zxc_image_options options;
  zxc_converter* converter;
} images;

static void images_destroy(zxc_processor* self) {
  zxc_converter_free(((images*)self)->converter);
  free(self);
}

static void images_process(zxc_processor* self, const zxc_frame* frame,
                           zxc_context* context) {
  const images* me = (const images*)self;
  const zxc_image_options* options = &me->options;
  zxc_result result = {0};
  zxc_frame part;
  if (!zxc_frame_crop_picture(frame, options->left, options->top,
                              options->right, options->bottom, &part)) {
    context->fail(context, "the crop is outside of the picture");
    return;
  }
  if (!zxc_convert(me->converter, &part, options, &result)) {
    context->fail(context, "the frame cannot be converted");
    return;
  }
  result.frame_width = frame->width;
  result.frame_height = frame->height;
  result.crop_x = part.crop_x;
  result.crop_y = part.crop_y;
  result.crop_width = part.width;
  result.crop_height = part.height;
  zxc_context_emit_owned(context, &result);
}

zxc_processor* zxc_images_create(const zxc_image_options* options) {
  images* me = calloc(1, sizeof *me);
  if (me == NULL) return NULL;
  me->converter = zxc_converter_create();
  if (me->converter == NULL) {
    free(me);
    return NULL;
  }
  me->base.abi_version = ZXC_ABI_VERSION;
  me->base.struct_size = sizeof me->base;
  me->base.destroy = images_destroy;
  me->base.process = images_process;
  me->options = *options;
  return &me->base;
}
