// The choice of a mode, the frames of V4L2 as the core gets them, and the
// permission that the nodes of the cameras give.
#include <linux/videodev2.h>
#include <sys/stat.h>
#include <unistd.h>

#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>

// clang-format off
#include <jpeglib.h>
// clang-format on

#include "check.h"
#include "mode_choice.h"
#include "permission.h"
#include "pixels.h"

using namespace zx_camera;

namespace {

ModeCandidate Mode(int width, int height, double min, double max,
                   int work = 0) {
  return ModeCandidate{width, height, {RateRange{min, max}}, work};
}

void TheRateGoesBeforeTheWork() {
  // As webcams have it: YUYV is slow at large sizes, MJPEG is not.
  const std::vector<ModeCandidate> modes = {
      Mode(1920, 1080, 5, 5, 1), Mode(1920, 1080, 30, 30, 2),
      Mode(640, 480, 30, 30, 1), Mode(640, 480, 30, 30, 2)};
  CHECK(ChooseMode(modes, 1920, 1080, 30, 30)->index == 1);
  CHECK(ChooseMode(modes, 1920, 1080, 5, 5)->index == 0);
  CHECK(ChooseMode(modes, 640, 480, 30, 30)->index == 2);
}

Layout LayoutOf(uint32_t pixel_format, int32_t width, int32_t height,
                int32_t stride) {
  Layout layout;
  layout.pixel_format = pixel_format;
  layout.width = width;
  layout.height = height;
  layout.stride = stride;
  return layout;
}

/// NV12, NV21 and I420 in the buffers of the driver, rows with padding.
void FramesAsTheyAre() {
  // 6 by 4, rows of 8 bytes.
  std::vector<uint8_t> buffer(8 * 4 + 8 * 2, 0);
  zxc_frame frame = {};
  const Layout nv12 = LayoutOf(V4L2_PIX_FMT_NV12, 6, 4, 8);
  CHECK(DescribeFrame(nv12, buffer.data(), buffer.size(), &frame));
  CHECK(frame.format == ZXC_FORMAT_NV12 && frame.plane_count == 3);
  CHECK(frame.width == 6 && frame.height == 4);
  CHECK(frame.planes[0].row_stride == 8 && frame.planes[0].pixel_stride == 1);
  CHECK(frame.planes[1].data == buffer.data() + 32);
  CHECK(frame.planes[2].data == buffer.data() + 33);
  CHECK(frame.planes[1].width == 3 && frame.planes[1].height == 2);
  CHECK(frame.planes[1].row_stride == 8 && frame.planes[1].pixel_stride == 2);
  CHECK(frame.color_matrix == ZXC_MATRIX_BT601 && frame.full_range == 0);
  // The last row of chroma needs only its pixels, not its padding.
  CHECK(DescribeFrame(nv12, buffer.data(), 8 * 4 + 8 + 6, &frame));
  CHECK(!DescribeFrame(nv12, buffer.data(), 8 * 4 + 8 + 5, &frame));

  const Layout nv21 = LayoutOf(V4L2_PIX_FMT_NV21, 6, 4, 8);
  CHECK(DescribeFrame(nv21, buffer.data(), buffer.size(), &frame));
  CHECK(frame.format == ZXC_FORMAT_NV21);
  CHECK(frame.planes[1].data == buffer.data() + 33);
  CHECK(frame.planes[2].data == buffer.data() + 32);

  // Rows of 8 bytes, and of 4 for U and V.
  std::vector<uint8_t> i420(8 * 4 + 2 * 4 * 2, 0);
  const Layout yu12 = LayoutOf(V4L2_PIX_FMT_YUV420, 6, 4, 8);
  CHECK(DescribeFrame(yu12, i420.data(), i420.size(), &frame));
  CHECK(frame.format == ZXC_FORMAT_I420);
  CHECK(frame.planes[1].data == i420.data() + 32);
  CHECK(frame.planes[2].data == i420.data() + 40);
  CHECK(frame.planes[1].row_stride == 4 && frame.planes[1].pixel_stride == 1);
  CHECK(!DescribeFrame(yu12, i420.data(), i420.size() - 1, &frame));

  CHECK(!DescribeFrame(LayoutOf(V4L2_PIX_FMT_YUYV, 6, 4, 12), buffer.data(),
                       buffer.size(), &frame));
}

void Yuyv() {
  // 4 by 3, rows of 10 bytes: Y0 U Y1 V for each two pixels.
  const int32_t stride = 10;
  std::vector<uint8_t> yuyv(stride * 3, 0xee);
  for (int row = 0; row < 3; row++) {
    for (int pair = 0; pair < 2; pair++) {
      uint8_t* at = yuyv.data() + row * stride + pair * 4;
      at[0] = static_cast<uint8_t>(10 * row + 2 * pair);
      at[1] = static_cast<uint8_t>(100 + 10 * row + pair);
      at[2] = static_cast<uint8_t>(10 * row + 2 * pair + 1);
      at[3] = static_cast<uint8_t>(200 + 10 * row + pair);
    }
  }
  const Layout layout = LayoutOf(V4L2_PIX_FMT_YUYV, 4, 3, stride);
  std::vector<uint8_t> out(Nv12Size(4, 3), 0);
  CHECK(out.size() == 4 * 4 * 3 / 2);
  zxc_frame frame = {};
  CHECK(YuyvToNv12(layout, yuyv.data(), yuyv.size(), out.data(), &frame));
  CHECK(frame.format == ZXC_FORMAT_NV12 && frame.plane_count == 3);
  CHECK(frame.width == 4 && frame.height == 3);
  CHECK(frame.planes[0].data == out.data() && frame.planes[0].row_stride == 4);
  for (int row = 0; row < 3; row++) {
    for (int x = 0; x < 4; x++) {
      CHECK(frame.planes[0].data[row * 4 + x] == 10 * row + x);
    }
  }
  // Of each pair of rows, the colors of the first.
  CHECK(frame.planes[1].width == 2 && frame.planes[1].height == 2);
  CHECK(frame.planes[1].row_stride == 4 && frame.planes[1].pixel_stride == 2);
  CHECK(frame.planes[2].data == frame.planes[1].data + 1);
  for (int row = 0; row < 2; row++) {
    for (int pair = 0; pair < 2; pair++) {
      const uint8_t* uv = frame.planes[1].data + row * 4 + pair * 2;
      CHECK(uv[0] == 100 + 20 * row + pair);
      CHECK(uv[1] == 200 + 20 * row + pair);
    }
  }
  // The last row needs only its pixels.
  CHECK(YuyvToNv12(layout, yuyv.data(), stride * 2 + 8, out.data(), &frame));
  CHECK(!YuyvToNv12(layout, yuyv.data(), stride * 2 + 7, out.data(), &frame));
  // Rows too short for the width.
  CHECK(!YuyvToNv12(LayoutOf(V4L2_PIX_FMT_YUYV, 4, 3, 6), yuyv.data(),
                    yuyv.size(), out.data(), &frame));
}

int Near(int a, int b) { return std::abs(a - b) <= 3; }

/// A JPEG whose Y grows to the right, U downwards and V to the right, with
/// colors in every other row (4:2:0) or in every row (4:2:2).
std::vector<uint8_t> Jpeg(int width, int height, bool every_row) {
  jpeg_compress_struct info;
  jpeg_error_mgr error;
  info.err = jpeg_std_error(&error);
  jpeg_create_compress(&info);
  unsigned char* data = nullptr;
  unsigned long size = 0;
  jpeg_mem_dest(&info, &data, &size);
  info.image_width = static_cast<JDIMENSION>(width);
  info.image_height = static_cast<JDIMENSION>(height);
  info.input_components = 3;
  info.in_color_space = JCS_YCbCr;
  jpeg_set_defaults(&info);
  jpeg_set_colorspace(&info, JCS_YCbCr);
  jpeg_set_quality(&info, 100, TRUE);
  info.comp_info[0].h_samp_factor = 2;
  info.comp_info[0].v_samp_factor = every_row ? 1 : 2;
  info.comp_info[1].h_samp_factor = info.comp_info[1].v_samp_factor = 1;
  info.comp_info[2].h_samp_factor = info.comp_info[2].v_samp_factor = 1;
  jpeg_start_compress(&info, TRUE);
  std::vector<uint8_t> row(static_cast<size_t>(width) * 3);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      row[x * 3] = static_cast<uint8_t>(16 + 4 * x);
      row[x * 3 + 1] = static_cast<uint8_t>(64 + 4 * y);
      row[x * 3 + 2] = static_cast<uint8_t>(64 + 2 * x);
    }
    JSAMPROW rows[1] = {row.data()};
    jpeg_write_scanlines(&info, rows, 1);
  }
  jpeg_finish_compress(&info);
  jpeg_destroy_compress(&info);
  std::vector<uint8_t> jpeg(data, data + size);
  std::free(data);
  return jpeg;
}

void DecodesJpeg(int width, int height, bool every_row) {
  const std::vector<uint8_t> jpeg = Jpeg(width, height, every_row);
  const Layout layout = LayoutOf(V4L2_PIX_FMT_MJPEG, width, height, 0);
  std::vector<uint8_t> out(JpegSize(width, height), 0);
  zxc_frame frame = {};
  CHECK(DecodeJpeg(layout, jpeg.data(), jpeg.size(), out.data(), &frame));
  CHECK(frame.format == ZXC_FORMAT_I420 && frame.plane_count == 3);
  CHECK(frame.width == width && frame.height == height);
  CHECK(frame.full_range == 1 && frame.color_matrix == ZXC_MATRIX_BT601);
  const zxc_plane& y = frame.planes[0];
  const zxc_plane& u = frame.planes[1];
  const zxc_plane& v = frame.planes[2];
  CHECK(u.width == (width + 1) / 2 && u.height == (height + 1) / 2);
  CHECK(u.pixel_stride == 1 && u.row_stride == v.row_stride);
  // Within the memory given.
  CHECK(v.data + (v.height - 1) * v.row_stride + v.width <=
        out.data() + out.size());
  int wrong = 0;
  for (int row = 0; row < height; row++) {
    for (int x = 0; x < width; x++) {
      if (!Near(y.data[row * y.row_stride + x], 16 + 4 * x)) wrong++;
    }
  }
  for (int row = 0; row < u.height; row++) {
    for (int x = 0; x < u.width; x++) {
      // The average of the two pixels and, of 4:2:0, of the two rows; of
      // 4:2:2 the first of the two rows.
      const int u_wanted = every_row ? 64 + 8 * row : 64 + 8 * row + 2;
      if (!Near(u.data[row * u.row_stride + x], u_wanted)) wrong++;
      if (!Near(v.data[row * v.row_stride + x], 64 + 4 * x + 1)) wrong++;
    }
  }
  CHECK(wrong == 0);
}

void Jpegs() {
  DecodesJpeg(32, 16, false);
  DecodesJpeg(32, 16, true);
  // Sizes that are not whole blocks.
  DecodesJpeg(40, 24, false);
  DecodesJpeg(40, 24, true);

  const std::vector<uint8_t> jpeg = Jpeg(32, 16, false);
  std::vector<uint8_t> out(JpegSize(64, 64), 0);
  zxc_frame frame = {};
  // Another size than the camera said.
  CHECK(!DecodeJpeg(LayoutOf(V4L2_PIX_FMT_MJPEG, 16, 16, 0), jpeg.data(),
                    jpeg.size(), out.data(), &frame));
  // Not a JPEG, and a broken one.
  const Layout layout = LayoutOf(V4L2_PIX_FMT_MJPEG, 32, 16, 0);
  std::vector<uint8_t> broken(jpeg.size(), 0x55);
  CHECK(!DecodeJpeg(layout, broken.data(), broken.size(), out.data(), &frame));
  broken[0] = 0xff;
  broken[1] = 0xd8;
  CHECK(!DecodeJpeg(layout, broken.data(), broken.size(), out.data(), &frame));
  CHECK(!DecodeJpeg(layout, jpeg.data(), 3, out.data(), &frame));
}

void Colors() {
  Layout layout;
  // What webcams say: sRGB, and nothing of the matrix and range.
  ReadColors(V4L2_COLORSPACE_SRGB, V4L2_YCBCR_ENC_DEFAULT,
             V4L2_QUANTIZATION_DEFAULT, &layout);
  CHECK(layout.matrix == ZXC_MATRIX_BT601 && !layout.full_range);
  ReadColors(V4L2_COLORSPACE_REC709, V4L2_YCBCR_ENC_DEFAULT,
             V4L2_QUANTIZATION_DEFAULT, &layout);
  CHECK(layout.matrix == ZXC_MATRIX_BT709 && !layout.full_range);
  ReadColors(V4L2_COLORSPACE_JPEG, V4L2_YCBCR_ENC_DEFAULT,
             V4L2_QUANTIZATION_DEFAULT, &layout);
  CHECK(layout.matrix == ZXC_MATRIX_BT601 && layout.full_range);
  ReadColors(V4L2_COLORSPACE_BT2020, V4L2_YCBCR_ENC_DEFAULT,
             V4L2_QUANTIZATION_DEFAULT, &layout);
  CHECK(layout.matrix == ZXC_MATRIX_BT2020 && !layout.full_range);
  ReadColors(V4L2_COLORSPACE_SRGB, V4L2_YCBCR_ENC_709,
             V4L2_QUANTIZATION_FULL_RANGE, &layout);
  CHECK(layout.matrix == ZXC_MATRIX_BT709 && layout.full_range);
}

void Permission() {
  char folder[] = "/tmp/zx_camera_test_XXXXXX";
  CHECK(mkdtemp(folder) != nullptr);
  const std::string mine = std::string(folder) + "/video0";
  const std::string theirs = std::string(folder) + "/video1";
  for (const std::string& path : {mine, theirs}) {
    std::FILE* file = std::fopen(path.c_str(), "w");
    CHECK(file != nullptr);
    if (file != nullptr) std::fclose(file);
  }
  chmod(theirs.c_str(), 0);
  const std::string none = std::string(folder) + "/video9";
  CHECK(permission::CheckNodes({}) == ZX_CAMERA_PERMISSION_MESSAGE_GRANTED);
  CHECK(permission::CheckNodes({none}) == ZX_CAMERA_PERMISSION_MESSAGE_GRANTED);
  CHECK(permission::CheckNodes({theirs, mine}) ==
        ZX_CAMERA_PERMISSION_MESSAGE_GRANTED);
  // Root opens everything.
  if (geteuid() != 0) {
    CHECK(permission::CheckNodes({theirs, none}) ==
          ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED);
  }
  unlink(mine.c_str());
  unlink(theirs.c_str());
  rmdir(folder);
}

}  // namespace

int main() {
  TheRateGoesBeforeTheWork();
  FramesAsTheyAre();
  Yuyv();
  Jpegs();
  Colors();
  Permission();
  return finish();
}
