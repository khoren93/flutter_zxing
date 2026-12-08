// The choice of a mode, the frames of V4L2 as the core gets them, and the
// permission that the nodes of the cameras give. The core itself reads the
// frames, to tell that they are what the camera gave.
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
#include "zxc.h"
extern "C" {
#include "zxc_internal.h"
}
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
  layout.strides[0] = stride;
  return layout;
}

bool Describe(const Layout& layout, const uint8_t* data, size_t used,
              zxc_frame* frame) {
  const Bytes bytes{data, used};
  return DescribeFrame(layout, &bytes, 1, frame);
}

/// NV12, NV21 and I420 in the buffers of the driver, rows with padding.
void FramesAsTheyAre() {
  // 6 by 4, rows of 8 bytes.
  std::vector<uint8_t> buffer(8 * 4 + 8 * 2, 0);
  zxc_frame frame = {};
  const Layout nv12 = LayoutOf(V4L2_PIX_FMT_NV12, 6, 4, 8);
  CHECK(Describe(nv12, buffer.data(), buffer.size(), &frame));
  CHECK(frame.format == ZXC_FORMAT_NV12 && frame.plane_count == 3);
  CHECK(frame.width == 6 && frame.height == 4);
  CHECK(frame.planes[0].row_stride == 8 && frame.planes[0].pixel_stride == 1);
  CHECK(frame.planes[1].data == buffer.data() + 32);
  CHECK(frame.planes[2].data == buffer.data() + 33);
  CHECK(frame.planes[1].width == 3 && frame.planes[1].height == 2);
  CHECK(frame.planes[1].row_stride == 8 && frame.planes[1].pixel_stride == 2);
  CHECK(frame.color_matrix == ZXC_MATRIX_BT601 && frame.full_range == 0);
  // The last row of chroma needs only its pixels, not its padding.
  CHECK(Describe(nv12, buffer.data(), 8 * 4 + 8 + 6, &frame));
  CHECK(!Describe(nv12, buffer.data(), 8 * 4 + 8 + 5, &frame));

  const Layout nv21 = LayoutOf(V4L2_PIX_FMT_NV21, 6, 4, 8);
  CHECK(Describe(nv21, buffer.data(), buffer.size(), &frame));
  CHECK(frame.format == ZXC_FORMAT_NV21);
  CHECK(frame.planes[1].data == buffer.data() + 33);
  CHECK(frame.planes[2].data == buffer.data() + 32);

  // Rows of 8 bytes, and of 4 for U and V.
  std::vector<uint8_t> i420(8 * 4 + 2 * 4 * 2, 0);
  const Layout yu12 = LayoutOf(V4L2_PIX_FMT_YUV420, 6, 4, 8);
  CHECK(Describe(yu12, i420.data(), i420.size(), &frame));
  CHECK(frame.format == ZXC_FORMAT_I420);
  CHECK(frame.planes[1].data == i420.data() + 32);
  CHECK(frame.planes[2].data == i420.data() + 40);
  CHECK(frame.planes[1].row_stride == 4 && frame.planes[1].pixel_stride == 1);
  CHECK(Describe(yu12, i420.data(), i420.size() - 1, &frame));
  CHECK(!Describe(yu12, i420.data(), i420.size() - 2, &frame));

  // Not one the core reads as it is, and planes of memory that the format
  // does not have.
  CHECK(!Describe(LayoutOf(V4L2_PIX_FMT_YUYV, 6, 4, 12), buffer.data(),
                  buffer.size(), &frame));
  const Bytes two[2] = {{buffer.data(), buffer.size()},
                        {buffer.data(), buffer.size()}};
  CHECK(!DescribeFrame(nv12, two, 2, &frame));
  CHECK(!DescribeFrame(LayoutOf(V4L2_PIX_FMT_NV12M, 6, 4, 8), two, 1, &frame));
  // Rows shorter than the width.
  CHECK(!Describe(LayoutOf(V4L2_PIX_FMT_NV12, 6, 4, 5), buffer.data(),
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
  CHECK(CopySize(layout) == out.size());
  zxc_frame frame = {};
  CHECK(PackedYuvToNv12(layout, yuyv.data(), yuyv.size(), out.data(), &frame));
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
  CHECK(
      PackedYuvToNv12(layout, yuyv.data(), stride * 2 + 8, out.data(), &frame));
  CHECK(!PackedYuvToNv12(layout, yuyv.data(), stride * 2 + 7, out.data(),
                         &frame));
  // Rows too short for the width.
  CHECK(!PackedYuvToNv12(LayoutOf(V4L2_PIX_FMT_YUYV, 4, 3, 6), yuyv.data(),
                         yuyv.size(), out.data(), &frame));
}

// Every format, as V4L2 describes it: frames of a pattern, which the core
// turns into I420 or RGBA that must be that pattern.

uint8_t YAt(int x, int y) { return static_cast<uint8_t>(16 + 5 * x + 11 * y); }
// Of the colors of a pair of pixels: in row `row` of colors in memory.
uint8_t UAt(int pair, int row) {
  return static_cast<uint8_t>(60 + 3 * pair + 7 * row);
}
uint8_t VAt(int pair, int row) {
  return static_cast<uint8_t>(200 - 3 * pair - 5 * row);
}

/// A YUV format of planes: where they are, as the documentation of V4L2
/// tells.
struct PlanesCase {
  uint32_t fourcc;
  int buffers;
  bool interleaved;
  bool v_first;
  bool every_row;
};

/// The core's I420 of the frame, or empty.
std::vector<uint8_t> AsImage(const zxc_frame& frame, int32_t format) {
  if (!zxc_frame_is_sound(&frame)) return {};
  zxc_converter* converter = zxc_converter_create();
  zxc_image_options options = {};
  options.format = format;
  options.right = 1;
  options.bottom = 1;
  zxc_result image = {};
  std::vector<uint8_t> pixels;
  if (zxc_convert(converter, &frame, &options, &image) &&
      image.width == frame.width && image.height == frame.height) {
    pixels.assign(image.data, image.data + image.size);
  }
  zxc_free(image.data);
  zxc_converter_free(converter);
  return pixels;
}

/// Whether I420 is the pattern: of 4:2:2, the colors of the even rows.
bool IsPattern(const std::vector<uint8_t>& i420, int w, int h, bool every_row) {
  const int cw = (w + 1) / 2, ch = (h + 1) / 2;
  if (i420.size() != static_cast<size_t>(w * h + 2 * cw * ch)) return false;
  int wrong = 0;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) wrong += i420[y * w + x] != YAt(x, y);
  }
  const uint8_t* u = i420.data() + w * h;
  const uint8_t* v = u + cw * ch;
  for (int row = 0; row < ch; row++) {
    const int from = every_row ? 2 * row : row;
    for (int pair = 0; pair < cw; pair++) {
      wrong += u[row * cw + pair] != UAt(pair, from);
      wrong += v[row * cw + pair] != VAt(pair, from);
    }
  }
  return wrong == 0;
}

void PlanesOf(const PlanesCase& c, int w, int h) {
  const int cw = (w + 1) / 2, ch = (h + 1) / 2;
  const int rows = c.every_row ? h : ch;
  // Rows with padding, as drivers have them.
  const int y_stride = w + 6;
  const int c_stride = c.buffers == 1
                           ? (c.interleaved ? y_stride : y_stride / 2)
                           : (c.interleaved ? 2 * cw : cw) + 5;
  std::vector<uint8_t> y_plane(y_stride * h, 0xee);
  std::vector<uint8_t> first(c_stride * rows, 0xee);
  std::vector<uint8_t> second(c.interleaved ? 0 : c_stride * rows, 0xee);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) y_plane[y * y_stride + x] = YAt(x, y);
  }
  for (int row = 0; row < rows; row++) {
    for (int pair = 0; pair < cw; pair++) {
      const uint8_t u = UAt(pair, row), v = VAt(pair, row);
      if (c.interleaved) {
        first[row * c_stride + 2 * pair] = c.v_first ? v : u;
        first[row * c_stride + 2 * pair + 1] = c.v_first ? u : v;
      } else {
        first[row * c_stride + pair] = c.v_first ? v : u;
        second[row * c_stride + pair] = c.v_first ? u : v;
      }
    }
  }
  Layout layout = LayoutOf(c.fourcc, w, h, y_stride);
  std::vector<uint8_t> whole;
  std::vector<Bytes> bytes;
  if (c.buffers == 1) {
    whole = y_plane;
    whole.insert(whole.end(), first.begin(), first.end());
    whole.insert(whole.end(), second.begin(), second.end());
    bytes.push_back(Bytes{whole.data(), whole.size()});
  } else {
    layout.strides[1] = layout.strides[2] = c_stride;
    bytes.push_back(Bytes{y_plane.data(), y_plane.size()});
    bytes.push_back(Bytes{first.data(), first.size()});
    if (!c.interleaved) bytes.push_back(Bytes{second.data(), second.size()});
  }
  CHECK(static_cast<int>(bytes.size()) == c.buffers);
  CHECK(WorkOf(c.fourcc) == 0 && CopySize(layout) == 0);
  zxc_frame frame = {};
  CHECK(ReadFrame(layout, bytes.data(), c.buffers, nullptr, &frame));
  CHECK(IsPattern(AsImage(frame, ZXC_FORMAT_I420), w, h, c.every_row));
  // The last row of the last plane needs only its pixels.
  bytes.back().used -= c_stride - (c.interleaved ? 2 * cw : cw);
  CHECK(ReadFrame(layout, bytes.data(), c.buffers, nullptr, &frame));
  bytes.back().used -= 1;
  CHECK(!ReadFrame(layout, bytes.data(), c.buffers, nullptr, &frame));
}

void PackedOf(uint32_t fourcc, int y0, int y1, int u, int v, int w, int h) {
  const int cw = (w + 1) / 2;
  const int stride = cw * 4 + 3;
  std::vector<uint8_t> data(stride * h, 0xee);
  for (int y = 0; y < h; y++) {
    for (int pair = 0; pair < cw; pair++) {
      uint8_t* at = data.data() + y * stride + pair * 4;
      at[y0] = YAt(2 * pair, y);
      // Of an odd width, the last Y is that of no pixel.
      at[y1] = 2 * pair + 1 < w ? YAt(2 * pair + 1, y) : 0;
      at[u] = UAt(pair, y);
      at[v] = VAt(pair, y);
    }
  }
  const Layout layout = LayoutOf(fourcc, w, h, stride);
  CHECK(WorkOf(fourcc) == 1);
  std::vector<uint8_t> copy(CopySize(layout), 0);
  const Bytes bytes{data.data(), data.size()};
  zxc_frame frame = {};
  CHECK(ReadFrame(layout, &bytes, 1, copy.data(), &frame));
  CHECK(IsPattern(AsImage(frame, ZXC_FORMAT_I420), w, h, true));
}

/// RGB in any order: R, G and B of each pixel, and what of them is where.
void RgbOf(uint32_t fourcc, int bytes, int r, int g, int b, int w, int h) {
  const int stride = w * bytes + 5;
  std::vector<uint8_t> data(stride * h, 0);
  std::vector<uint8_t> wanted;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      uint8_t* at = data.data() + y * stride + x * bytes;
      const int red = 8 * x + 1, green = 4 * y + 2, blue = 8 * (x + y) + 3;
      if (bytes == 2) {
        // RGB565, little-endian: 5, 6 and 5 bits, which become 8.
        const int word = (red & 31) << 11 | (green & 63) << 5 | (blue & 31);
        at[0] = static_cast<uint8_t>(word);
        at[1] = static_cast<uint8_t>(word >> 8);
        wanted.push_back(
            static_cast<uint8_t>((red & 31) << 3 | (red & 31) >> 2));
        wanted.push_back(
            static_cast<uint8_t>((green & 63) << 2 | (green & 63) >> 4));
        wanted.push_back(
            static_cast<uint8_t>((blue & 31) << 3 | (blue & 31) >> 2));
      } else {
        // What is not a color: nothing, which must not become transparent.
        for (int i = 0; i < bytes; i++) at[i] = 0;
        at[r] = static_cast<uint8_t>(red);
        at[g] = static_cast<uint8_t>(green);
        at[b] = static_cast<uint8_t>(blue);
        wanted.push_back(static_cast<uint8_t>(red));
        wanted.push_back(static_cast<uint8_t>(green));
        wanted.push_back(static_cast<uint8_t>(blue));
      }
      wanted.push_back(255);
    }
  }
  const Layout layout = LayoutOf(fourcc, w, h, stride);
  CHECK(WorkOf(fourcc) == 1);
  std::vector<uint8_t> copy(CopySize(layout), 0);
  const Bytes all{data.data(), data.size()};
  zxc_frame frame = {};
  CHECK(ReadFrame(layout, &all, 1, copy.data(), &frame));
  CHECK(frame.format == ZXC_FORMAT_RGBA && frame.plane_count == 1);
  CHECK(AsImage(frame, ZXC_FORMAT_RGBA) == wanted);
  // The last row needs only its pixels.
  const Bytes fewer{data.data(), data.size() - 5};
  CHECK(ReadFrame(layout, &fewer, 1, copy.data(), &frame));
  const Bytes too_few{data.data(), data.size() - 6};
  CHECK(!ReadFrame(layout, &too_few, 1, copy.data(), &frame));
}

void EveryFormat() {
  const PlanesCase planes[] = {
      {V4L2_PIX_FMT_NV12, 1, true, false, false},
      {V4L2_PIX_FMT_NV21, 1, true, true, false},
      {V4L2_PIX_FMT_NV16, 1, true, false, true},
      {V4L2_PIX_FMT_NV61, 1, true, true, true},
      {V4L2_PIX_FMT_YUV420, 1, false, false, false},
      {V4L2_PIX_FMT_YVU420, 1, false, true, false},
      {V4L2_PIX_FMT_YUV422P, 1, false, false, true},
      {V4L2_PIX_FMT_NV12M, 2, true, false, false},
      {V4L2_PIX_FMT_NV21M, 2, true, true, false},
      {V4L2_PIX_FMT_NV16M, 2, true, false, true},
      {V4L2_PIX_FMT_NV61M, 2, true, true, true},
      {V4L2_PIX_FMT_YUV420M, 3, false, false, false},
      {V4L2_PIX_FMT_YVU420M, 3, false, true, false},
      {V4L2_PIX_FMT_YUV422M, 3, false, false, true},
      {V4L2_PIX_FMT_YVU422M, 3, false, true, true},
  };
  for (const PlanesCase& c : planes) {
    PlanesOf(c, 6, 4);
    PlanesOf(c, 7, 5);
  }
  for (const int w : {6, 7}) {
    PackedOf(V4L2_PIX_FMT_YUYV, 0, 2, 1, 3, w, 5);
    PackedOf(V4L2_PIX_FMT_YVYU, 0, 2, 3, 1, w, 5);
    PackedOf(V4L2_PIX_FMT_UYVY, 1, 3, 0, 2, w, 5);
    PackedOf(V4L2_PIX_FMT_VYUY, 1, 3, 2, 0, w, 5);
    RgbOf(V4L2_PIX_FMT_RGB565, 2, 0, 0, 0, w, 5);
    RgbOf(V4L2_PIX_FMT_RGB24, 3, 0, 1, 2, w, 5);
    RgbOf(V4L2_PIX_FMT_BGR24, 3, 2, 1, 0, w, 5);
    RgbOf(V4L2_PIX_FMT_RGBX32, 4, 0, 1, 2, w, 5);
    RgbOf(V4L2_PIX_FMT_RGBA32, 4, 0, 1, 2, w, 5);
    RgbOf(V4L2_PIX_FMT_XBGR32, 4, 2, 1, 0, w, 5);
    RgbOf(V4L2_PIX_FMT_ABGR32, 4, 2, 1, 0, w, 5);
    RgbOf(V4L2_PIX_FMT_BGR32, 4, 2, 1, 0, w, 5);
    RgbOf(V4L2_PIX_FMT_XRGB32, 4, 1, 2, 3, w, 5);
    RgbOf(V4L2_PIX_FMT_ARGB32, 4, 1, 2, 3, w, 5);
    RgbOf(V4L2_PIX_FMT_RGB32, 4, 1, 2, 3, w, 5);
    RgbOf(V4L2_PIX_FMT_BGRX32, 4, 3, 2, 1, w, 5);
    RgbOf(V4L2_PIX_FMT_BGRA32, 4, 3, 2, 1, w, 5);
  }
  // Those of JPEG, and those the plugin does not read: infrared, Bayer, H.264.
  CHECK(WorkOf(V4L2_PIX_FMT_MJPEG) == 2 && WorkOf(V4L2_PIX_FMT_JPEG) == 2);
  CHECK(!WorkOf(V4L2_PIX_FMT_GREY) && !WorkOf(V4L2_PIX_FMT_SGRBG8) &&
        !WorkOf(V4L2_PIX_FMT_H264));
  // What drivers that do not tell the bytes of a row mean.
  CHECK(DefaultStride(V4L2_PIX_FMT_UYVY, 7) == 16);
  CHECK(DefaultStride(V4L2_PIX_FMT_BGR24, 7) == 21);
  CHECK(DefaultStride(V4L2_PIX_FMT_XRGB32, 7) == 28);
  CHECK(DefaultStride(V4L2_PIX_FMT_NV12M, 7) == 7);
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

// What /dev/video* nodes are cameras, by their capabilities.
void CameraNodes() {
  constexpr uint32_t kStreams = V4L2_CAP_STREAMING;
  // A camera of USB; one of planes of memory of their own, as of boards.
  CHECK(IsCameraNode(V4L2_CAP_VIDEO_CAPTURE | kStreams |
                     V4L2_CAP_EXT_PIX_FORMAT));
  CHECK(IsCameraNode(V4L2_CAP_VIDEO_CAPTURE_MPLANE | kStreams));
  // Its node of metadata; one without streaming.
  CHECK(!IsCameraNode(V4L2_CAP_META_CAPTURE | kStreams));
  CHECK(!IsCameraNode(V4L2_CAP_VIDEO_CAPTURE | V4L2_CAP_READWRITE));
  // A codec; a loopback for output.
  CHECK(!IsCameraNode(V4L2_CAP_VIDEO_M2M_MPLANE | kStreams));
  CHECK(
      !IsCameraNode(V4L2_CAP_VIDEO_CAPTURE | V4L2_CAP_VIDEO_OUTPUT | kStreams));
  // Of the media controller, as those of vimc or of a sensor of a board.
  CHECK(!IsCameraNode(V4L2_CAP_VIDEO_CAPTURE | kStreams |
                      V4L2_CAP_EXT_PIX_FORMAT | V4L2_CAP_IO_MC));
}

int main() {
  CameraNodes();
  TheRateGoesBeforeTheWork();
  FramesAsTheyAre();
  Yuyv();
  EveryFormat();
  Jpegs();
  Colors();
  Permission();
  return finish();
}
