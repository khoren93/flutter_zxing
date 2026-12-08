// What PipeWire tells, read: the formats of camera nodes, the format a stream
// gets, and its errors. No PipeWire runs: the params are built here.
#include <linux/videodev2.h>
#include <spa/param/format-utils.h>
#include <spa/param/video/format-utils.h>
#include <spa/pod/builder.h>
#include <spa/pod/parser.h>

#include <cerrno>
#include <vector>

#include "check.h"
#include "portal.h"
#include "spa_formats.h"

using namespace zx_camera;

namespace {

/// As a camera node of V4L2 in PipeWire has them: a format, a size and the
/// rates in a choice.
const spa_pod* Raw(spa_pod_builder* b, uint32_t format, uint32_t width,
                   uint32_t height) {
  const spa_rectangle size = SPA_RECTANGLE(width, height);
  const spa_fraction thirty = SPA_FRACTION(30, 1);
  const spa_fraction fifteen = SPA_FRACTION(15, 1);
  const spa_fraction ntsc = SPA_FRACTION(30000, 1001);
  return static_cast<const spa_pod*>(spa_pod_builder_add_object(
      b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat, SPA_FORMAT_mediaType,
      SPA_POD_Id(SPA_MEDIA_TYPE_video), SPA_FORMAT_mediaSubtype,
      SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw), SPA_FORMAT_VIDEO_format,
      SPA_POD_Id(format), SPA_FORMAT_VIDEO_size, SPA_POD_Rectangle(&size),
      SPA_FORMAT_VIDEO_framerate,
      SPA_POD_CHOICE_ENUM_Fraction(4, &thirty, &thirty, &ntsc, &fifteen)));
}

void EnumFormats() {
  uint8_t memory[4096];
  std::vector<Format> formats;

  spa_pod_builder b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  ReadEnumFormat(Raw(&b, SPA_VIDEO_FORMAT_NV12, 640, 480), &formats);
  CHECK(formats.size() == 1);
  const Format& nv12 = formats[0];
  CHECK(nv12.pixel_format == V4L2_PIX_FMT_NV12 && nv12.work == 0);
  CHECK(nv12.width == 640 && nv12.height == 480);
  // The alternatives of the choice, not its default once more.
  CHECK(nv12.rates.size() == 3);
  CHECK(nv12.rates[0].min == 30 && nv12.rates[0].max == 30);
  CHECK(nv12.rates[1].max > 29.97 && nv12.rates[1].max < 29.98);
  CHECK(nv12.rates[2].min == 15);

  // Formats in a choice, those the plugin does not read left out; sizes and
  // rates as ranges.
  formats.clear();
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  const spa_rectangle size = SPA_RECTANGLE(640, 480);
  const spa_rectangle least = SPA_RECTANGLE(160, 120);
  const spa_rectangle most = SPA_RECTANGLE(1920, 1080);
  const spa_fraction rate = SPA_FRACTION(30, 1);
  const spa_fraction slowest = SPA_FRACTION(1, 1);
  const spa_fraction fastest = SPA_FRACTION(60, 1);
  ReadEnumFormat(static_cast<const spa_pod*>(spa_pod_builder_add_object(
                     &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
                     SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
                     SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw),
                     SPA_FORMAT_VIDEO_format,
                     SPA_POD_CHOICE_ENUM_Id(
                         4, SPA_VIDEO_FORMAT_YUY2, SPA_VIDEO_FORMAT_YUY2,
                         SPA_VIDEO_FORMAT_GRAY8, SPA_VIDEO_FORMAT_BGRx),
                     SPA_FORMAT_VIDEO_size,
                     SPA_POD_CHOICE_RANGE_Rectangle(&size, &least, &most),
                     SPA_FORMAT_VIDEO_framerate,
                     SPA_POD_CHOICE_RANGE_Fraction(&rate, &slowest, &fastest))),
                 &formats);
  // YUYV and XBGR32, each at the usual sizes from 1920x1080 to 320x240.
  CHECK(formats.size() == 2 * 8);
  CHECK(formats.front().pixel_format == V4L2_PIX_FMT_YUYV);
  CHECK(formats.back().pixel_format == V4L2_PIX_FMT_XBGR32);
  CHECK(formats.front().width == 1920 && formats.front().height == 1080);
  CHECK(formats.back().width == 320 && formats.back().height == 240);
  CHECK(formats.back().work == 1);
  CHECK(formats.front().rates.size() == 1);
  CHECK(formats.front().rates[0].min == 1 &&
        formats.front().rates[0].max == 60);

  // MJPEG has no format of pixels; without rates, the usual one.
  formats.clear();
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  ReadEnumFormat(
      static_cast<const spa_pod*>(spa_pod_builder_add_object(
          &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
          SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
          SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_mjpg),
          SPA_FORMAT_VIDEO_size, SPA_POD_Rectangle(&most))),
      &formats);
  CHECK(formats.size() == 1 && formats[0].pixel_format == V4L2_PIX_FMT_MJPEG);
  CHECK(formats[0].work == 2 && formats[0].rates[0].max == 30);

  // Not those of a layout of the GPU, nor H.264, nor audio.
  formats.clear();
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  ReadEnumFormat(static_cast<const spa_pod*>(spa_pod_builder_add_object(
                     &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
                     SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
                     SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw),
                     SPA_FORMAT_VIDEO_format, SPA_POD_Id(SPA_VIDEO_FORMAT_NV12),
                     SPA_FORMAT_VIDEO_modifier, SPA_POD_Long(0x100000000000001),
                     SPA_FORMAT_VIDEO_size, SPA_POD_Rectangle(&size))),
                 &formats);
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  ReadEnumFormat(
      static_cast<const spa_pod*>(spa_pod_builder_add_object(
          &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
          SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
          SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_h264),
          SPA_FORMAT_VIDEO_size, SPA_POD_Rectangle(&size))),
      &formats);
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  ReadEnumFormat(
      static_cast<const spa_pod*>(spa_pod_builder_add_object(
          &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
          SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_audio),
          SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw))),
      &formats);
  ReadEnumFormat(nullptr, &formats);
  CHECK(formats.empty());
}

void Pixels() {
  // In memory as both name them.
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_I420) ==
        V4L2_PIX_FMT_YUV420);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_YV12) ==
        V4L2_PIX_FMT_YVU420);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_RGBA) ==
        V4L2_PIX_FMT_RGBA32);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_BGRA) ==
        V4L2_PIX_FMT_ABGR32);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_xRGB) ==
        V4L2_PIX_FMT_XRGB32);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_ABGR) ==
        V4L2_PIX_FMT_BGRA32);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, SPA_VIDEO_FORMAT_GRAY8) == 0);
  CHECK(FourccOfSpa(SPA_MEDIA_SUBTYPE_mjpg, 0) == V4L2_PIX_FMT_MJPEG);
  // Every one of them is one the plugin reads.
  for (uint32_t format = 0; format < 200; format++) {
    const uint32_t fourcc = FourccOfSpa(SPA_MEDIA_SUBTYPE_raw, format);
    if (fourcc != 0) CHECK(WorkOf(fourcc).has_value());
  }
  CHECK(InPlanesOf(V4L2_PIX_FMT_NV12) == V4L2_PIX_FMT_NV12M);
  CHECK(InPlanesOf(V4L2_PIX_FMT_YUV420) == V4L2_PIX_FMT_YUV420M);
  CHECK(InPlanesOf(V4L2_PIX_FMT_YUYV) == 0);
}

void Formats() {
  uint8_t memory[1024];
  spa_pod_builder b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  const Format nv12{V4L2_PIX_FMT_NV12, 1280, 720, {{30, 30}}, 0};
  const spa_pod* asked = BuildFormat(&b, nv12, 29.97);
  CHECK(asked != nullptr);
  uint32_t media_type = 0, media_subtype = 0, format = 0;
  spa_rectangle size = {};
  CHECK(spa_format_parse(asked, &media_type, &media_subtype) >= 0);
  CHECK(media_type == SPA_MEDIA_TYPE_video &&
        media_subtype == SPA_MEDIA_SUBTYPE_raw);
  CHECK(spa_pod_parse_object(asked, SPA_TYPE_OBJECT_Format, nullptr,
                             SPA_FORMAT_VIDEO_format, SPA_POD_Id(&format),
                             SPA_FORMAT_VIDEO_size,
                             SPA_POD_Rectangle(&size)) >= 0);
  const spa_pod_prop* rate_prop =
      spa_pod_find_prop(asked, nullptr, SPA_FORMAT_VIDEO_framerate);
  CHECK(rate_prop != nullptr);
  const spa_pod* rate = &rate_prop->value;
  CHECK(format == SPA_VIDEO_FORMAT_NV12);
  CHECK(size.width == 1280 && size.height == 720);
  // A range about the rate, which has 30000/1001 in it.
  uint32_t count = 0, choice = 0;
  const spa_pod* values = spa_pod_get_values(rate, &count, &choice);
  CHECK(choice == SPA_CHOICE_Range && count == 3);
  const auto* fractions =
      static_cast<const spa_fraction*>(SPA_POD_BODY_CONST(values));
  const double ntsc = 30000.0 / 1001;
  CHECK(fractions[1].num / static_cast<double>(fractions[1].denom) < ntsc);
  CHECK(fractions[2].num / static_cast<double>(fractions[2].denom) > ntsc);

  // MJPEG: no format of pixels.
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  const spa_pod* jpeg =
      BuildFormat(&b, Format{V4L2_PIX_FMT_MJPEG, 640, 480, {}, 2}, 30);
  CHECK(spa_format_parse(jpeg, &media_type, &media_subtype) >= 0);
  CHECK(media_subtype == SPA_MEDIA_SUBTYPE_mjpg);

  // What a stream got: fixed, with its colors.
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  const spa_rectangle got = SPA_RECTANGLE(1280, 720);
  const spa_fraction thirty = SPA_FRACTION(30, 1);
  Layout layout;
  CHECK(ReadFormat(
      static_cast<const spa_pod*>(spa_pod_builder_add_object(
          &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_Format, SPA_FORMAT_mediaType,
          SPA_POD_Id(SPA_MEDIA_TYPE_video), SPA_FORMAT_mediaSubtype,
          SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw), SPA_FORMAT_VIDEO_format,
          SPA_POD_Id(SPA_VIDEO_FORMAT_YUY2), SPA_FORMAT_VIDEO_size,
          SPA_POD_Rectangle(&got), SPA_FORMAT_VIDEO_framerate,
          SPA_POD_Fraction(&thirty), SPA_FORMAT_VIDEO_colorMatrix,
          SPA_POD_Id(SPA_VIDEO_COLOR_MATRIX_BT709), SPA_FORMAT_VIDEO_colorRange,
          SPA_POD_Id(SPA_VIDEO_COLOR_RANGE_0_255))),
      &layout));
  CHECK(layout.pixel_format == V4L2_PIX_FMT_YUYV);
  CHECK(layout.width == 1280 && layout.height == 720);
  CHECK(layout.matrix == ZXC_MATRIX_BT709 && layout.full_range);
  b = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  CHECK(ReadFormat(
      static_cast<const spa_pod*>(spa_pod_builder_add_object(
          &b, SPA_TYPE_OBJECT_Format, SPA_PARAM_Format, SPA_FORMAT_mediaType,
          SPA_POD_Id(SPA_MEDIA_TYPE_video), SPA_FORMAT_mediaSubtype,
          SPA_POD_Id(SPA_MEDIA_SUBTYPE_mjpg), SPA_FORMAT_VIDEO_size,
          SPA_POD_Rectangle(&got), SPA_FORMAT_VIDEO_framerate,
          SPA_POD_Fraction(&thirty))),
      &layout));
  CHECK(layout.pixel_format == V4L2_PIX_FMT_MJPEG && layout.width == 1280);
  CHECK(!ReadFormat(nullptr, &layout));
}

void Errors() {
  CHECK(ErrnoOfPipeWire("Device or resource busy") == EBUSY);
  CHECK(ErrnoOfPipeWire("no target node available") == ENODEV);
  CHECK(ErrnoOfPipeWire("Permission denied") == EACCES);
  CHECK(ErrnoOfPipeWire("something else") == EIO);
  CHECK(ErrnoOfPipeWire(nullptr) == EIO);
  // A camera of USB as libcamera names it, and those of boards.
  CHECK(IsLibcameraUvc("\\_SB_.PCI0.XHC_.RHUB.HS07-7:1.0-04f2:b6dd"));
  CHECK(IsLibcameraUvc("/base/soc/usb@7e980000-1.2:1.0-046d:0825"));
  CHECK(!IsLibcameraUvc("/base/soc/i2c0mux/i2c@1/ov5647@36"));
  CHECK(!IsLibcameraUvc("\\_SB_.PCI0.LNK0"));
  CHECK(!IsLibcameraUvc("platform/vimc.0 Sensor B"));
  CHECK(!IsLibcameraUvc(""));
  CHECK(!IsLibcameraUvc("/base/soc/usb@7e980000-1.2:1.0_046d:0825"));
  CHECK(!IsLibcameraUvc("/base/soc/usb@7e980000-1.2:1.0-046d:08g5"));
  // The answers of the portal.
  CHECK(portal::PermissionOf(0) == ZX_CAMERA_PERMISSION_MESSAGE_GRANTED);
  // The portal says 1 for every no, which it keeps.
  CHECK(portal::PermissionOf(1) == ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED);
  CHECK(portal::PermissionOf(2) == ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED);
}

}  // namespace

int main() {
  EnumFormats();
  Pixels();
  Formats();
  Errors();
  return finish();
}
