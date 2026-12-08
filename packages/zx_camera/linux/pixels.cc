#include "pixels.h"

#include <linux/videodev2.h>

#include <csetjmp>
#include <cstdio>
#include <optional>

// clang-format off
#include <jpeglib.h>
// clang-format on

namespace zx_camera {

namespace {

constexpr int32_t kBlock = 16;

int32_t RoundUp(int32_t value, int32_t to) {
  return (value + to - 1) / to * to;
}

void SetPlane(zxc_plane* plane, const uint8_t* data, int32_t width,
              int32_t height, int32_t row_stride, int32_t pixel_stride) {
  plane->data = data;
  plane->width = width;
  plane->height = height;
  plane->row_stride = row_stride;
  plane->pixel_stride = pixel_stride;
}

void Start(const Layout& layout, int32_t format, zxc_frame* frame) {
  frame->format = format;
  frame->width = layout.width;
  frame->height = layout.height;
  frame->plane_count = 3;
  frame->color_matrix = layout.matrix;
  frame->full_range = layout.full_range ? 1 : 0;
}

/// How the planes of a YUV format that the core reads as it is lie.
struct Planar {
  /// Planes of memory: 1, or one for each plane.
  int buffers;
  /// U and V in one plane, as of NV12.
  bool interleaved;
  /// V before U.
  bool v_first;
  /// Colors in every row: 4:2:2.
  bool every_row;
};

std::optional<Planar> PlanarOf(uint32_t pixel_format) {
  switch (pixel_format) {
    case V4L2_PIX_FMT_NV12:
      return Planar{1, true, false, false};
    case V4L2_PIX_FMT_NV21:
      return Planar{1, true, true, false};
    case V4L2_PIX_FMT_NV16:
      return Planar{1, true, false, true};
    case V4L2_PIX_FMT_NV61:
      return Planar{1, true, true, true};
    case V4L2_PIX_FMT_YUV420:
      return Planar{1, false, false, false};
    case V4L2_PIX_FMT_YVU420:
      return Planar{1, false, true, false};
    case V4L2_PIX_FMT_YUV422P:
      return Planar{1, false, false, true};
    case V4L2_PIX_FMT_NV12M:
      return Planar{2, true, false, false};
    case V4L2_PIX_FMT_NV21M:
      return Planar{2, true, true, false};
    case V4L2_PIX_FMT_NV16M:
      return Planar{2, true, false, true};
    case V4L2_PIX_FMT_NV61M:
      return Planar{2, true, true, true};
    case V4L2_PIX_FMT_YUV420M:
      return Planar{3, false, false, false};
    case V4L2_PIX_FMT_YVU420M:
      return Planar{3, false, true, false};
    case V4L2_PIX_FMT_YUV422M:
      return Planar{3, false, false, true};
    case V4L2_PIX_FMT_YVU422M:
      return Planar{3, false, true, true};
    default:
      return std::nullopt;
  }
}

/// Where Y of the first and the second pixel, U and V are in the 4 bytes of
/// two pixels of packed 4:2:2.
struct Packed {
  int y0;
  int y1;
  int u;
  int v;
};

std::optional<Packed> PackedOf(uint32_t pixel_format) {
  switch (pixel_format) {
    case V4L2_PIX_FMT_YUYV:
      return Packed{0, 2, 1, 3};
    case V4L2_PIX_FMT_YVYU:
      return Packed{0, 2, 3, 1};
    case V4L2_PIX_FMT_UYVY:
      return Packed{1, 3, 0, 2};
    case V4L2_PIX_FMT_VYUY:
      return Packed{1, 3, 2, 0};
    default:
      return std::nullopt;
  }
}

/// The bytes of a pixel of RGB and where R, G and B are in them, in memory:
/// of 2 bytes, RGB565 in the bits of a little-endian word.
struct Rgb {
  int bytes;
  int r;
  int g;
  int b;
};

std::optional<Rgb> RgbOf(uint32_t pixel_format) {
  switch (pixel_format) {
    case V4L2_PIX_FMT_RGB565:
      return Rgb{2, 0, 0, 0};
    case V4L2_PIX_FMT_RGB24:
      return Rgb{3, 0, 1, 2};
    case V4L2_PIX_FMT_BGR24:
      return Rgb{3, 2, 1, 0};
    case V4L2_PIX_FMT_RGBX32:
    case V4L2_PIX_FMT_RGBA32:
      return Rgb{4, 0, 1, 2};
    case V4L2_PIX_FMT_XBGR32:
    case V4L2_PIX_FMT_ABGR32:
    case V4L2_PIX_FMT_BGR32:
      return Rgb{4, 2, 1, 0};
    case V4L2_PIX_FMT_XRGB32:
    case V4L2_PIX_FMT_ARGB32:
    case V4L2_PIX_FMT_RGB32:
      return Rgb{4, 1, 2, 3};
    case V4L2_PIX_FMT_BGRX32:
    case V4L2_PIX_FMT_BGRA32:
      return Rgb{4, 3, 2, 1};
    default:
      return std::nullopt;
  }
}

bool IsJpeg(uint32_t pixel_format) {
  return pixel_format == V4L2_PIX_FMT_MJPEG ||
         pixel_format == V4L2_PIX_FMT_JPEG;
}

/// An error of libjpeg goes back to the call, not out of the process.
struct JpegError {
  jpeg_error_mgr manager;
  std::jmp_buf back;
};

void OnJpegError(j_common_ptr info) {
  std::longjmp(reinterpret_cast<JpegError*>(info->err)->back, 1);
}

// Broken frames are dropped without a word.
void OnJpegMessage(j_common_ptr) {}

}  // namespace

bool IsCameraNode(uint32_t caps) {
  return (caps & (V4L2_CAP_VIDEO_CAPTURE | V4L2_CAP_VIDEO_CAPTURE_MPLANE)) !=
             0 &&
         (caps & V4L2_CAP_STREAMING) != 0 &&
         (caps & (V4L2_CAP_VIDEO_M2M | V4L2_CAP_VIDEO_M2M_MPLANE |
                  V4L2_CAP_VIDEO_OUTPUT | V4L2_CAP_VIDEO_OUTPUT_MPLANE |
                  V4L2_CAP_IO_MC)) == 0;
}

std::optional<int> WorkOf(uint32_t pixel_format) {
  if (PlanarOf(pixel_format)) return 0;
  if (PackedOf(pixel_format) || RgbOf(pixel_format)) return 1;
  if (IsJpeg(pixel_format)) return 2;
  return std::nullopt;
}

int32_t DefaultStride(uint32_t pixel_format, int32_t width) {
  if (PackedOf(pixel_format)) return (width + 1) / 2 * 4;
  if (const std::optional<Rgb> rgb = RgbOf(pixel_format)) {
    return width * rgb->bytes;
  }
  return width;
}

void ReadColors(uint32_t colorspace, uint32_t ycbcr_enc, uint32_t quantization,
                Layout* layout) {
  if (ycbcr_enc == V4L2_YCBCR_ENC_DEFAULT) {
    ycbcr_enc = V4L2_MAP_YCBCR_ENC_DEFAULT(colorspace);
  }
  if (quantization == V4L2_QUANTIZATION_DEFAULT) {
    quantization = V4L2_MAP_QUANTIZATION_DEFAULT(false, colorspace, ycbcr_enc);
  }
  switch (ycbcr_enc) {
    case V4L2_YCBCR_ENC_709:
    case V4L2_YCBCR_ENC_XV709:
      layout->matrix = ZXC_MATRIX_BT709;
      break;
    case V4L2_YCBCR_ENC_BT2020:
    case V4L2_YCBCR_ENC_BT2020_CONST_LUM:
      layout->matrix = ZXC_MATRIX_BT2020;
      break;
    default:
      layout->matrix = ZXC_MATRIX_BT601;
  }
  layout->full_range = quantization == V4L2_QUANTIZATION_FULL_RANGE;
}

size_t CopySize(const Layout& layout) {
  if (PackedOf(layout.pixel_format)) {
    return Nv12Size(layout.width, layout.height);
  }
  if (RgbOf(layout.pixel_format)) return RgbaSize(layout.width, layout.height);
  if (IsJpeg(layout.pixel_format)) {
    return JpegSize(layout.width, layout.height);
  }
  return 0;
}

bool ReadFrame(const Layout& layout, const Bytes* bytes, int count,
               uint8_t* copy, zxc_frame* frame) {
  if (PlanarOf(layout.pixel_format)) {
    return DescribeFrame(layout, bytes, count, frame);
  }
  if (count != 1 || copy == nullptr) return false;
  const uint8_t* data = bytes[0].data;
  const size_t used = bytes[0].used;
  if (PackedOf(layout.pixel_format)) {
    return PackedYuvToNv12(layout, data, used, copy, frame);
  }
  if (RgbOf(layout.pixel_format)) {
    return RgbToRgba(layout, data, used, copy, frame);
  }
  if (IsJpeg(layout.pixel_format)) {
    return DecodeJpeg(layout, data, used, copy, frame);
  }
  return false;
}

bool DescribeFrame(const Layout& layout, const Bytes* bytes, int count,
                   zxc_frame* frame) {
  const std::optional<Planar> planar = PlanarOf(layout.pixel_format);
  if (!planar || count != planar->buffers) return false;
  const int32_t w = layout.width, h = layout.height;
  const int32_t cw = (w + 1) / 2, ch = (h + 1) / 2;
  // Y, then UV or U and V: their rows in memory, and the bytes of a row.
  const int planes = planar->interleaved ? 2 : 3;
  const int32_t rows[3] = {h, planar->every_row ? h : ch,
                           planar->every_row ? h : ch};
  const int32_t row_bytes[3] = {w, planar->interleaved ? 2 * cw : cw, cw};
  const uint8_t* starts[3];
  int32_t strides[3];
  size_t room[3];  // Filled bytes from the start of each.
  if (planar->buffers == 1) {
    // One after another, those of colors with rows half as long if they are
    // not interleaved.
    const int32_t s = layout.strides[0];
    size_t offset = 0;
    for (int i = 0; i < planes; i++) {
      if (offset > bytes[0].used) return false;
      strides[i] = i == 0 || planar->interleaved ? s : s / 2;
      starts[i] = bytes[0].data + offset;
      room[i] = bytes[0].used - offset;
      offset += static_cast<size_t>(strides[i]) * static_cast<size_t>(rows[i]);
    }
  } else {
    for (int i = 0; i < planes; i++) {
      strides[i] = layout.strides[i];
      starts[i] = bytes[i].data;
      room[i] = bytes[i].used;
    }
  }
  for (int i = 0; i < planes; i++) {
    // The last row needs only its pixels.
    if (starts[i] == nullptr || strides[i] < row_bytes[i] ||
        room[i] <
            static_cast<size_t>(strides[i]) * static_cast<size_t>(rows[i] - 1) +
                static_cast<size_t>(row_bytes[i])) {
      return false;
    }
  }
  // Of 4:2:2, every other row of colors.
  const int32_t skip = planar->every_row ? 2 : 1;
  SetPlane(&frame->planes[0], starts[0], w, h, strides[0], 1);
  if (planar->interleaved) {
    Start(layout, planar->v_first ? ZXC_FORMAT_NV21 : ZXC_FORMAT_NV12, frame);
    const uint8_t* first = starts[1];
    const int32_t stride = strides[1] * skip;
    SetPlane(&frame->planes[1], planar->v_first ? first + 1 : first, cw, ch,
             stride, 2);
    SetPlane(&frame->planes[2], planar->v_first ? first : first + 1, cw, ch,
             stride, 2);
  } else {
    Start(layout, ZXC_FORMAT_I420, frame);
    const int u = planar->v_first ? 2 : 1, v = planar->v_first ? 1 : 2;
    SetPlane(&frame->planes[1], starts[u], cw, ch, strides[u] * skip, 1);
    SetPlane(&frame->planes[2], starts[v], cw, ch, strides[v] * skip, 1);
  }
  return true;
}

size_t Nv12Size(int32_t width, int32_t height) {
  const size_t w = static_cast<size_t>(RoundUp(width, 2));
  const size_t h = static_cast<size_t>(RoundUp(height, 2));
  return w * h * 3 / 2;
}

bool PackedYuvToNv12(const Layout& layout, const uint8_t* data, size_t used,
                     uint8_t* out, zxc_frame* frame) {
  const std::optional<Packed> packed = PackedOf(layout.pixel_format);
  const int32_t w = layout.width, h = layout.height, s = layout.strides[0];
  const int32_t cw = (w + 1) / 2, ch = (h + 1) / 2;
  const int32_t stride = RoundUp(w, 2);
  if (!packed || s < cw * 4 ||
      used < static_cast<size_t>(s) * static_cast<size_t>(h - 1) +
                 static_cast<size_t>(cw) * 4) {
    return false;
  }
  const int y0 = packed->y0, y1 = packed->y1, u = packed->u, v = packed->v;
  uint8_t* y_plane = out;
  uint8_t* uv_plane = out + static_cast<size_t>(stride) * RoundUp(h, 2);
  for (int32_t row = 0; row < h; row++) {
    const uint8_t* in = data + static_cast<size_t>(row) * s;
    uint8_t* y = y_plane + static_cast<size_t>(row) * stride;
    if (row % 2 == 0) {
      uint8_t* uv = uv_plane + static_cast<size_t>(row / 2) * stride;
      for (int32_t x = 0; x < cw; x++, in += 4) {
        y[2 * x] = in[y0];
        y[2 * x + 1] = in[y1];
        uv[2 * x] = in[u];
        uv[2 * x + 1] = in[v];
      }
    } else {
      for (int32_t x = 0; x < cw; x++, in += 4) {
        y[2 * x] = in[y0];
        y[2 * x + 1] = in[y1];
      }
    }
  }
  Start(layout, ZXC_FORMAT_NV12, frame);
  SetPlane(&frame->planes[0], y_plane, w, h, stride, 1);
  SetPlane(&frame->planes[1], uv_plane, cw, ch, stride, 2);
  SetPlane(&frame->planes[2], uv_plane + 1, cw, ch, stride, 2);
  return true;
}

size_t RgbaSize(int32_t width, int32_t height) {
  return static_cast<size_t>(width) * static_cast<size_t>(height) * 4;
}

bool RgbToRgba(const Layout& layout, const uint8_t* data, size_t used,
               uint8_t* out, zxc_frame* frame) {
  const std::optional<Rgb> rgb = RgbOf(layout.pixel_format);
  const int32_t w = layout.width, h = layout.height, s = layout.strides[0];
  if (!rgb || s < w * rgb->bytes ||
      used < static_cast<size_t>(s) * static_cast<size_t>(h - 1) +
                 static_cast<size_t>(w * rgb->bytes)) {
    return false;
  }
  const int bytes = rgb->bytes, r = rgb->r, g = rgb->g, b = rgb->b;
  for (int32_t row = 0; row < h; row++) {
    const uint8_t* in = data + static_cast<size_t>(row) * s;
    uint8_t* to = out + static_cast<size_t>(row) * w * 4;
    if (bytes == 2) {
      for (int32_t x = 0; x < w; x++, in += 2, to += 4) {
        const unsigned word = in[0] | static_cast<unsigned>(in[1]) << 8;
        const unsigned red = word >> 11, green = (word >> 5) & 63,
                       blue = word & 31;
        to[0] = static_cast<uint8_t>(red << 3 | red >> 2);
        to[1] = static_cast<uint8_t>(green << 2 | green >> 4);
        to[2] = static_cast<uint8_t>(blue << 3 | blue >> 2);
        to[3] = 255;
      }
    } else {
      for (int32_t x = 0; x < w; x++, in += bytes, to += 4) {
        to[0] = in[r];
        to[1] = in[g];
        to[2] = in[b];
        to[3] = 255;
      }
    }
  }
  frame->format = ZXC_FORMAT_RGBA;
  frame->width = w;
  frame->height = h;
  frame->plane_count = 1;
  frame->color_matrix = ZXC_MATRIX_BT601;
  frame->full_range = 1;
  SetPlane(&frame->planes[0], out, w, h, w * 4, 4);
  return true;
}

size_t JpegSize(int32_t width, int32_t height) {
  const size_t rows = static_cast<size_t>(RoundUp(height, kBlock));
  const size_t y = static_cast<size_t>(RoundUp(width, kBlock));
  const size_t c = static_cast<size_t>(RoundUp((width + 1) / 2, kBlock));
  return rows * (y + 2 * c);
}

bool DecodeJpeg(const Layout& layout, const uint8_t* data, size_t used,
                uint8_t* out, zxc_frame* frame) {
  if (used < 4 || data[0] != 0xff || data[1] != 0xd8) return false;
  jpeg_decompress_struct info;
  JpegError error;
  info.err = jpeg_std_error(&error.manager);
  error.manager.error_exit = OnJpegError;
  error.manager.output_message = OnJpegMessage;
  jpeg_create_decompress(&info);
  // Nothing but plain data lives across the jump.
  if (setjmp(error.back) != 0) {
    jpeg_destroy_decompress(&info);
    return false;
  }
  jpeg_mem_src(&info, data, static_cast<unsigned long>(used));
  jpeg_read_header(&info, TRUE);
  const int32_t w = layout.width, h = layout.height;
  const bool sampled = info.num_components == 3 &&
                       info.jpeg_color_space == JCS_YCbCr &&
                       info.comp_info[0].h_samp_factor == 2 &&
                       (info.comp_info[0].v_samp_factor == 1 ||
                        info.comp_info[0].v_samp_factor == 2) &&
                       info.comp_info[1].h_samp_factor == 1 &&
                       info.comp_info[1].v_samp_factor == 1 &&
                       info.comp_info[2].h_samp_factor == 1 &&
                       info.comp_info[2].v_samp_factor == 1;
  if (!sampled || static_cast<int32_t>(info.image_width) != w ||
      static_cast<int32_t>(info.image_height) != h) {
    jpeg_destroy_decompress(&info);
    return false;
  }
  info.raw_data_out = TRUE;
  info.out_color_space = JCS_YCbCr;
  jpeg_start_decompress(&info);
  // Colors in every row (4:2:2) or in every other one (4:2:0).
  const int32_t color_rows = info.comp_info[0].v_samp_factor == 1 ? 1 : 2;
  const int32_t y_stride = RoundUp(w, kBlock);
  const int32_t c_stride = RoundUp((w + 1) / 2, kBlock);
  const int32_t rows = RoundUp(h, kBlock);
  uint8_t* y_plane = out;
  uint8_t* u_plane = y_plane + static_cast<size_t>(y_stride) * rows;
  uint8_t* v_plane = u_plane + static_cast<size_t>(c_stride) * rows;
  const int32_t lines = info.max_v_samp_factor * DCTSIZE;
  JSAMPROW y_rows[2 * DCTSIZE], u_rows[DCTSIZE], v_rows[DCTSIZE];
  JSAMPARRAY planes[3] = {y_rows, u_rows, v_rows};
  while (info.output_scanline < info.output_height) {
    const int32_t line = static_cast<int32_t>(info.output_scanline);
    for (int32_t i = 0; i < lines; i++) {
      y_rows[i] = y_plane + static_cast<size_t>(line + i) * y_stride;
    }
    const int32_t color_line = line / color_rows;
    for (int32_t i = 0; i < DCTSIZE; i++) {
      u_rows[i] = u_plane + static_cast<size_t>(color_line + i) * c_stride;
      v_rows[i] = v_plane + static_cast<size_t>(color_line + i) * c_stride;
    }
    if (jpeg_read_raw_data(&info, planes, static_cast<JDIMENSION>(lines)) ==
        0) {
      break;
    }
  }
  const bool whole = info.output_scanline >= info.output_height;
  if (whole) jpeg_finish_decompress(&info);
  jpeg_destroy_decompress(&info);
  if (!whole) return false;
  Layout jpeg = layout;
  jpeg.matrix = ZXC_MATRIX_BT601;
  jpeg.full_range = true;
  Start(jpeg, ZXC_FORMAT_I420, frame);
  const int32_t cw = (w + 1) / 2, ch = (h + 1) / 2;
  SetPlane(&frame->planes[0], y_plane, w, h, y_stride, 1);
  // Of a 4:2:2 JPEG, every other row of color.
  SetPlane(&frame->planes[1], u_plane, cw, ch, c_stride * (3 - color_rows), 1);
  SetPlane(&frame->planes[2], v_plane, cw, ch, c_stride * (3 - color_rows), 1);
  return true;
}

}  // namespace zx_camera
