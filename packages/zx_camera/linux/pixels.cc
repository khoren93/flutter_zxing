#include "pixels.h"

#include <linux/videodev2.h>

#include <csetjmp>
#include <cstdio>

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

bool DescribeFrame(const Layout& layout, const uint8_t* data, size_t used,
                   zxc_frame* frame) {
  const int32_t w = layout.width, h = layout.height, s = layout.stride;
  const int32_t cw = (w + 1) / 2, ch = (h + 1) / 2;
  const size_t luma = static_cast<size_t>(s) * static_cast<size_t>(h);
  switch (layout.pixel_format) {
    case V4L2_PIX_FMT_NV12:
    case V4L2_PIX_FMT_NV21: {
      if (used < luma + static_cast<size_t>(s) * static_cast<size_t>(ch - 1) +
                     static_cast<size_t>(2 * cw)) {
        return false;
      }
      const bool nv12 = layout.pixel_format == V4L2_PIX_FMT_NV12;
      Start(layout, nv12 ? ZXC_FORMAT_NV12 : ZXC_FORMAT_NV21, frame);
      const uint8_t* uv = data + luma;
      SetPlane(&frame->planes[0], data, w, h, s, 1);
      SetPlane(&frame->planes[1], nv12 ? uv : uv + 1, cw, ch, s, 2);
      SetPlane(&frame->planes[2], nv12 ? uv + 1 : uv, cw, ch, s, 2);
      return true;
    }
    case V4L2_PIX_FMT_YUV420: {
      const int32_t cs = s / 2;
      const size_t chroma = static_cast<size_t>(cs) * static_cast<size_t>(ch);
      if (used < luma + 2 * chroma) return false;
      Start(layout, ZXC_FORMAT_I420, frame);
      SetPlane(&frame->planes[0], data, w, h, s, 1);
      SetPlane(&frame->planes[1], data + luma, cw, ch, cs, 1);
      SetPlane(&frame->planes[2], data + luma + chroma, cw, ch, cs, 1);
      return true;
    }
    default:
      return false;
  }
}

size_t Nv12Size(int32_t width, int32_t height) {
  const size_t w = static_cast<size_t>(RoundUp(width, 2));
  const size_t h = static_cast<size_t>(RoundUp(height, 2));
  return w * h * 3 / 2;
}

bool YuyvToNv12(const Layout& layout, const uint8_t* data, size_t used,
                uint8_t* out, zxc_frame* frame) {
  const int32_t w = layout.width, h = layout.height, s = layout.stride;
  const int32_t cw = (w + 1) / 2, ch = (h + 1) / 2;
  const int32_t stride = RoundUp(w, 2);
  if (s < cw * 4 || used < static_cast<size_t>(s) * static_cast<size_t>(h - 1) +
                               static_cast<size_t>(cw) * 4) {
    return false;
  }
  uint8_t* y_plane = out;
  uint8_t* uv_plane = out + static_cast<size_t>(stride) * RoundUp(h, 2);
  for (int32_t row = 0; row < h; row++) {
    const uint8_t* in = data + static_cast<size_t>(row) * s;
    uint8_t* y = y_plane + static_cast<size_t>(row) * stride;
    if (row % 2 == 0) {
      uint8_t* uv = uv_plane + static_cast<size_t>(row / 2) * stride;
      for (int32_t x = 0; x < cw; x++, in += 4) {
        y[2 * x] = in[0];
        y[2 * x + 1] = in[2];
        uv[2 * x] = in[1];
        uv[2 * x + 1] = in[3];
      }
    } else {
      for (int32_t x = 0; x < cw; x++, in += 4) {
        y[2 * x] = in[0];
        y[2 * x + 1] = in[2];
      }
    }
  }
  Start(layout, ZXC_FORMAT_NV12, frame);
  SetPlane(&frame->planes[0], y_plane, w, h, stride, 1);
  SetPlane(&frame->planes[1], uv_plane, cw, ch, stride, 2);
  SetPlane(&frame->planes[2], uv_plane + 1, cw, ch, stride, 2);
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
