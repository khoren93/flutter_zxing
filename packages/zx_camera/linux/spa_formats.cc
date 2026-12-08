#include "spa_formats.h"

#include <linux/videodev2.h>
#include <spa/param/format-utils.h>
#include <spa/param/video/format-utils.h>
#include <spa/pod/iter.h>
#include <spa/pod/parser.h>

#include <algorithm>
#include <cctype>
#include <cerrno>
#include <cmath>

namespace zx_camera {

namespace {

struct Pair {
  uint32_t spa;
  uint32_t fourcc;
};

// In memory, as both name them: RGBA of SPA is R, G, B, A, as RGBA32 of V4L2,
// and BGRA of SPA is ABGR32 of V4L2.
constexpr Pair kFormats[] = {
    {SPA_VIDEO_FORMAT_NV12, V4L2_PIX_FMT_NV12},
    {SPA_VIDEO_FORMAT_NV21, V4L2_PIX_FMT_NV21},
    {SPA_VIDEO_FORMAT_NV16, V4L2_PIX_FMT_NV16},
    {SPA_VIDEO_FORMAT_NV61, V4L2_PIX_FMT_NV61},
    {SPA_VIDEO_FORMAT_I420, V4L2_PIX_FMT_YUV420},
    {SPA_VIDEO_FORMAT_YV12, V4L2_PIX_FMT_YVU420},
    {SPA_VIDEO_FORMAT_Y42B, V4L2_PIX_FMT_YUV422P},
    {SPA_VIDEO_FORMAT_YUY2, V4L2_PIX_FMT_YUYV},
    {SPA_VIDEO_FORMAT_YVYU, V4L2_PIX_FMT_YVYU},
    {SPA_VIDEO_FORMAT_UYVY, V4L2_PIX_FMT_UYVY},
    {SPA_VIDEO_FORMAT_VYUY, V4L2_PIX_FMT_VYUY},
    {SPA_VIDEO_FORMAT_RGB16, V4L2_PIX_FMT_RGB565},
    {SPA_VIDEO_FORMAT_RGB, V4L2_PIX_FMT_RGB24},
    {SPA_VIDEO_FORMAT_BGR, V4L2_PIX_FMT_BGR24},
    {SPA_VIDEO_FORMAT_RGBA, V4L2_PIX_FMT_RGBA32},
    {SPA_VIDEO_FORMAT_RGBx, V4L2_PIX_FMT_RGBX32},
    {SPA_VIDEO_FORMAT_BGRA, V4L2_PIX_FMT_ABGR32},
    {SPA_VIDEO_FORMAT_BGRx, V4L2_PIX_FMT_XBGR32},
    {SPA_VIDEO_FORMAT_ARGB, V4L2_PIX_FMT_ARGB32},
    {SPA_VIDEO_FORMAT_xRGB, V4L2_PIX_FMT_XRGB32},
    {SPA_VIDEO_FORMAT_ABGR, V4L2_PIX_FMT_BGRA32},
    {SPA_VIDEO_FORMAT_xBGR, V4L2_PIX_FMT_BGRX32},
};

uint32_t SpaOf(uint32_t fourcc) {
  for (const Pair& pair : kFormats) {
    if (pair.fourcc == fourcc) return pair.spa;
  }
  return SPA_VIDEO_FORMAT_UNKNOWN;
}

/// The values of a property: of a choice, its alternatives, not its default;
/// of a range, its default, minimum and maximum. `T` is the type of a value.
template <typename T>
std::vector<T> ValuesOf(const spa_pod* pod, uint32_t* choice) {
  std::vector<T> values;
  if (pod == nullptr) return values;
  uint32_t count = 0;
  const spa_pod* first = spa_pod_get_values(pod, &count, choice);
  if (count == 0 || first->size < sizeof(T)) return values;
  const auto* all = static_cast<const T*>(SPA_POD_BODY_CONST(first));
  // The default of an enumeration is one of its values too.
  const uint32_t skip = *choice == SPA_CHOICE_Enum && count > 1 ? 1 : 0;
  for (uint32_t i = skip; i < count; i++) values.push_back(all[i]);
  return values;
}

/// The value of a property of an object, nullptr if it has none.
const spa_pod* ValueOf(const spa_pod* object, uint32_t key) {
  const spa_pod_prop* prop = spa_pod_find_prop(object, nullptr, key);
  return prop == nullptr ? nullptr : &prop->value;
}

bool Has(const std::string& text, const char* part) {
  return text.find(part) != std::string::npos;
}

double RateOf(const spa_fraction& fraction) {
  return fraction.denom == 0 ? 0
                             : static_cast<double>(fraction.num) /
                                   static_cast<double>(fraction.denom);
}

}  // namespace

uint32_t FourccOfSpa(uint32_t media_subtype, uint32_t video_format) {
  if (media_subtype == SPA_MEDIA_SUBTYPE_mjpg) return V4L2_PIX_FMT_MJPEG;
  if (media_subtype != SPA_MEDIA_SUBTYPE_raw) return 0;
  for (const Pair& pair : kFormats) {
    if (pair.spa == video_format) return pair.fourcc;
  }
  return 0;
}

uint32_t InPlanesOf(uint32_t pixel_format) {
  switch (pixel_format) {
    case V4L2_PIX_FMT_NV12:
      return V4L2_PIX_FMT_NV12M;
    case V4L2_PIX_FMT_NV21:
      return V4L2_PIX_FMT_NV21M;
    case V4L2_PIX_FMT_NV16:
      return V4L2_PIX_FMT_NV16M;
    case V4L2_PIX_FMT_NV61:
      return V4L2_PIX_FMT_NV61M;
    case V4L2_PIX_FMT_YUV420:
      return V4L2_PIX_FMT_YUV420M;
    case V4L2_PIX_FMT_YVU420:
      return V4L2_PIX_FMT_YVU420M;
    case V4L2_PIX_FMT_YUV422P:
      return V4L2_PIX_FMT_YUV422M;
    default:
      return 0;
  }
}

void ReadEnumFormat(const spa_pod* param, std::vector<Format>* formats) {
  uint32_t media_type = 0, media_subtype = 0;
  if (param == nullptr ||
      spa_format_parse(param, &media_type, &media_subtype) < 0 ||
      media_type != SPA_MEDIA_TYPE_video) {
    return;
  }
  // The values as they are, choices too: spa_pod_parse_object gives of a
  // choice only its first value (the headers of 1.6.2).
  const spa_pod* format_pod = ValueOf(param, SPA_FORMAT_VIDEO_format);
  const spa_pod* size_pod = ValueOf(param, SPA_FORMAT_VIDEO_size);
  const spa_pod* rate_pod = ValueOf(param, SPA_FORMAT_VIDEO_framerate);
  const spa_pod* modifier_pod = ValueOf(param, SPA_FORMAT_VIDEO_modifier);
  // Of buffers of the GPU in a layout of their own: not memory to read.
  uint32_t choice = SPA_CHOICE_None;
  for (const int64_t modifier : ValuesOf<int64_t>(modifier_pod, &choice)) {
    if (modifier != 0) return;
  }

  std::vector<uint32_t> fourccs;
  if (media_subtype == SPA_MEDIA_SUBTYPE_mjpg) {
    fourccs.push_back(V4L2_PIX_FMT_MJPEG);
  } else {
    for (const uint32_t format : ValuesOf<uint32_t>(format_pod, &choice)) {
      const uint32_t fourcc = FourccOfSpa(media_subtype, format);
      if (fourcc != 0) fourccs.push_back(fourcc);
    }
  }
  if (fourccs.empty()) return;

  std::vector<std::pair<int, int>> sizes;
  const std::vector<spa_rectangle> rectangles =
      ValuesOf<spa_rectangle>(size_pod, &choice);
  if (choice == SPA_CHOICE_Range || choice == SPA_CHOICE_Step) {
    // The default, the least and the most, and of steps the step.
    if (rectangles.size() < 3) return;
    const spa_rectangle step =
        rectangles.size() > 3 ? rectangles[3] : spa_rectangle{1, 1};
    sizes = UsualSizesWithin(static_cast<int>(rectangles[1].width),
                             static_cast<int>(rectangles[1].height),
                             static_cast<int>(rectangles[2].width),
                             static_cast<int>(rectangles[2].height),
                             static_cast<int>(step.width),
                             static_cast<int>(step.height));
    if (sizes.empty()) {
      sizes.emplace_back(static_cast<int>(rectangles[0].width),
                         static_cast<int>(rectangles[0].height));
    }
  } else {
    for (const spa_rectangle& size : rectangles) {
      if (size.width > 0 && size.height > 0) {
        sizes.emplace_back(static_cast<int>(size.width),
                           static_cast<int>(size.height));
      }
    }
  }

  std::vector<RateRange> rates;
  const std::vector<spa_fraction> fractions =
      ValuesOf<spa_fraction>(rate_pod, &choice);
  if (choice == SPA_CHOICE_Range || choice == SPA_CHOICE_Step) {
    if (fractions.size() >= 3 && RateOf(fractions[2]) > 0) {
      rates.push_back(RateRange{RateOf(fractions[1]), RateOf(fractions[2])});
    }
  } else {
    for (const spa_fraction& fraction : fractions) {
      const double rate = RateOf(fraction);
      if (rate > 0) rates.push_back(RateRange{rate, rate});
    }
  }
  // Without rates, as some nodes have it: the one cameras mostly give.
  if (rates.empty()) rates.push_back(RateRange{30, 30});

  for (const uint32_t fourcc : fourccs) {
    for (const auto& [width, height] : sizes) {
      formats->push_back(Format{fourcc, width, height, rates, *WorkOf(fourcc)});
    }
  }
}

const spa_pod* BuildFormat(spa_pod_builder* builder, const Format& format,
                           double rate) {
  const bool jpeg = format.pixel_format == V4L2_PIX_FMT_MJPEG;
  spa_pod_frame frame;
  spa_pod_builder_push_object(builder, &frame, SPA_TYPE_OBJECT_Format,
                              SPA_PARAM_EnumFormat);
  spa_pod_builder_add(
      builder, SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
      SPA_FORMAT_mediaSubtype,
      SPA_POD_Id(jpeg ? SPA_MEDIA_SUBTYPE_mjpg : SPA_MEDIA_SUBTYPE_raw), 0);
  if (!jpeg) {
    spa_pod_builder_add(builder, SPA_FORMAT_VIDEO_format,
                        SPA_POD_Id(SpaOf(format.pixel_format)), 0);
  }
  const spa_rectangle size =
      SPA_RECTANGLE(static_cast<uint32_t>(format.width),
                    static_cast<uint32_t>(format.height));
  // About the rate asked for: the node's own fractions, as 30000/1001, are
  // within it.
  const auto thousandths = [](double value) {
    return SPA_FRACTION(static_cast<uint32_t>(std::lround(value * 1000)), 1000);
  };
  const spa_fraction wanted = thousandths(rate);
  const spa_fraction least = thousandths(rate * 0.99);
  const spa_fraction most = thousandths(rate * 1.01);
  spa_pod_builder_add(builder, SPA_FORMAT_VIDEO_size, SPA_POD_Rectangle(&size),
                      SPA_FORMAT_VIDEO_framerate,
                      SPA_POD_CHOICE_RANGE_Fraction(&wanted, &least, &most), 0);
  return static_cast<const spa_pod*>(spa_pod_builder_pop(builder, &frame));
}

bool ReadFormat(const spa_pod* param, Layout* layout) {
  uint32_t media_type = 0, media_subtype = 0;
  if (param == nullptr ||
      spa_format_parse(param, &media_type, &media_subtype) < 0 ||
      media_type != SPA_MEDIA_TYPE_video) {
    return false;
  }
  if (media_subtype == SPA_MEDIA_SUBTYPE_mjpg) {
    spa_video_info_mjpg info = {};
    if (spa_format_video_mjpg_parse(param, &info) < 0) return false;
    *layout = Layout{};
    layout->pixel_format = V4L2_PIX_FMT_MJPEG;
    layout->width = static_cast<int32_t>(info.size.width);
    layout->height = static_cast<int32_t>(info.size.height);
    return layout->width > 0 && layout->height > 0;
  }
  if (media_subtype != SPA_MEDIA_SUBTYPE_raw) return false;
  spa_video_info_raw info = {};
  if (spa_format_video_raw_parse(param, &info) < 0) return false;
  const uint32_t fourcc = FourccOfSpa(media_subtype, info.format);
  if (fourcc == 0 || info.size.width == 0 || info.size.height == 0) {
    return false;
  }
  *layout = Layout{};
  layout->pixel_format = fourcc;
  layout->width = static_cast<int32_t>(info.size.width);
  layout->height = static_cast<int32_t>(info.size.height);
  switch (info.color_matrix) {
    case SPA_VIDEO_COLOR_MATRIX_BT709:
      layout->matrix = ZXC_MATRIX_BT709;
      break;
    case SPA_VIDEO_COLOR_MATRIX_BT2020:
      layout->matrix = ZXC_MATRIX_BT2020;
      break;
    default:
      layout->matrix = ZXC_MATRIX_BT601;
  }
  layout->full_range = info.color_range == SPA_VIDEO_COLOR_RANGE_0_255;
  return true;
}

int ErrnoOfPipeWire(const char* error) {
  if (error == nullptr) return EIO;
  std::string text(error);
  std::transform(text.begin(), text.end(), text.begin(), [](unsigned char c) {
    return static_cast<char>(std::tolower(c));
  });
  if (Has(text, "busy")) return EBUSY;
  if (Has(text, "permission") || Has(text, "not allowed")) return EACCES;
  if (Has(text, "no target") || Has(text, "not found") ||
      Has(text, "no such") || Has(text, "removed")) {
    return ENODEV;
  }
  return EIO;
}

bool IsLibcameraUvc(const std::string& path) {
  // libcamera names a camera of USB by its port, then its vendor and product:
  // "...-046d:0825".
  if (path.size() < 10) return false;
  const std::string end = path.substr(path.size() - 10);
  if (end[0] != '-' || end[5] != ':') return false;
  for (const size_t i : {1, 2, 3, 4, 6, 7, 8, 9}) {
    if (!std::isxdigit(static_cast<unsigned char>(end[i]))) return false;
  }
  return true;
}

}  // namespace zx_camera
