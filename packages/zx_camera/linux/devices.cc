#include "devices.h"

#include <dirent.h>
#include <fcntl.h>
#include <linux/videodev2.h>
#include <poll.h>
#include <sys/eventfd.h>
#include <sys/inotify.h>
#include <sys/ioctl.h>
#include <unistd.h>

#include <algorithm>
#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>
#include <utility>

#include "pipewire.h"
#include "pixels.h"

namespace zx_camera {

namespace {

int Ioctl(int fd, unsigned long request, void* arg) {
  int result;
  do {
    result = ioctl(fd, request, arg);
  } while (result == -1 && errno == EINTR);
  return result;
}

std::string ReadLine(const std::string& path) {
  std::ifstream file(path);
  std::string line;
  std::getline(file, line);
  return line;
}

/// The node's number: 0 of /dev/video0.
int NumberOf(const std::string& name) {
  return std::atoi(name.c_str() + std::strlen("video"));
}

/// The rates of a format at a size, in frames per second.
std::vector<RateRange> RatesOf(int fd, uint32_t type, uint32_t pixel_format,
                               int width, int height) {
  std::vector<RateRange> rates;
  v4l2_frmivalenum interval = {};
  interval.pixel_format = pixel_format;
  interval.width = static_cast<uint32_t>(width);
  interval.height = static_cast<uint32_t>(height);
  for (interval.index = 0;
       Ioctl(fd, VIDIOC_ENUM_FRAMEINTERVALS, &interval) == 0;
       interval.index++) {
    if (interval.type == V4L2_FRMIVAL_TYPE_DISCRETE) {
      const v4l2_fract& f = interval.discrete;
      if (f.numerator == 0 || f.denominator == 0) continue;
      const double rate = static_cast<double>(f.denominator) / f.numerator;
      rates.push_back(RateRange{rate, rate});
    } else {
      // A range: from the longest interval to the shortest.
      const v4l2_fract& longest = interval.stepwise.max;
      const v4l2_fract& shortest = interval.stepwise.min;
      if (longest.numerator == 0 || shortest.numerator == 0) break;
      rates.push_back(RateRange{
          static_cast<double>(longest.denominator) / longest.numerator,
          static_cast<double>(shortest.denominator) / shortest.numerator});
      break;
    }
  }
  if (rates.empty() && interval.index == 0) {
    // A driver that does not list them: the rate it has now.
    double rate = 30;  // What cameras mostly give, if it does not say.
    v4l2_streamparm parameters = {};
    parameters.type = type;
    if (Ioctl(fd, VIDIOC_G_PARM, &parameters) == 0) {
      const v4l2_fract& f = parameters.parm.capture.timeperframe;
      if (f.numerator != 0 && f.denominator != 0) {
        rate = static_cast<double>(f.denominator) / f.numerator;
      }
    }
    rates.push_back(RateRange{rate, rate});
  }
  return rates;
}

/// Of a driver that does not list the sizes of a format: the size it has now,
/// or the nearest one the format has.
std::vector<std::pair<int, int>> SizeNow(int fd, uint32_t type,
                                         uint32_t pixel_format) {
  v4l2_format format = {};
  format.type = type;
  if (Ioctl(fd, VIDIOC_G_FMT, &format) != 0) return {};
  const bool multiplanar = type == V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE;
  // Both begin with the width, the height and the pixel format. Fields of
  // packed structs: read and written, never referred to.
  const auto format_now = [&] {
    return multiplanar ? format.fmt.pix_mp.pixelformat
                       : format.fmt.pix.pixelformat;
  };
  if (format_now() != pixel_format) {
    if (multiplanar) {
      format.fmt.pix_mp.pixelformat = pixel_format;
    } else {
      format.fmt.pix.pixelformat = pixel_format;
    }
    if (Ioctl(fd, VIDIOC_TRY_FMT, &format) != 0 ||
        format_now() != pixel_format) {
      return {};
    }
  }
  const uint32_t width =
      multiplanar ? format.fmt.pix_mp.width : format.fmt.pix.width;
  const uint32_t height =
      multiplanar ? format.fmt.pix_mp.height : format.fmt.pix.height;
  if (width == 0 || height == 0) return {};
  return {{static_cast<int>(width), static_cast<int>(height)}};
}

std::vector<Format> FormatsOf(int fd, uint32_t type) {
  std::vector<Format> formats;
  v4l2_fmtdesc description = {};
  description.type = type;
  for (description.index = 0; Ioctl(fd, VIDIOC_ENUM_FMT, &description) == 0;
       description.index++) {
    const std::optional<int> work = WorkOf(description.pixelformat);
    if (!work) continue;
    v4l2_frmsizeenum size = {};
    size.pixel_format = description.pixelformat;
    std::vector<std::pair<int, int>> sizes;
    for (size.index = 0; Ioctl(fd, VIDIOC_ENUM_FRAMESIZES, &size) == 0;
         size.index++) {
      if (size.type == V4L2_FRMSIZE_TYPE_DISCRETE) {
        sizes.emplace_back(static_cast<int>(size.discrete.width),
                           static_cast<int>(size.discrete.height));
      } else {
        const v4l2_frmsize_stepwise& range = size.stepwise;
        sizes = UsualSizesWithin(static_cast<int>(range.min_width),
                                 static_cast<int>(range.min_height),
                                 static_cast<int>(range.max_width),
                                 static_cast<int>(range.max_height),
                                 static_cast<int>(range.step_width),
                                 static_cast<int>(range.step_height));
        break;
      }
    }
    // None listed, or none of the usual ones within its range.
    if (sizes.empty()) sizes = SizeNow(fd, type, description.pixelformat);
    for (const auto& [width, height] : sizes) {
      std::vector<RateRange> rates =
          RatesOf(fd, type, description.pixelformat, width, height);
      if (rates.empty()) continue;
      formats.push_back(Format{description.pixelformat, width, height,
                               std::move(rates), *work});
    }
  }
  return formats;
}

}  // namespace

const char kPortalCamera[] = "portal";

namespace devices {

ZxCameraFacingMessage FacingOf(const std::string& removable,
                               const std::string& panel) {
  if (removable != "fixed") return ZX_CAMERA_FACING_MESSAGE_EXTERNAL;
  return panel == "back" ? ZX_CAMERA_FACING_MESSAGE_BACK
                         : ZX_CAMERA_FACING_MESSAGE_FRONT;
}

ZxCameraFacingMessage FacingOfNode(const std::string& name) {
  const std::string usb = "/sys/class/video4linux/" + name + "/device/..";
  return FacingOf(ReadLine(usb + "/removable"),
                  ReadLine(usb + "/port/physical_location/panel"));
}

std::vector<Device> All(const Sources& sources) {
  std::vector<Device> all;
  if (sources.v4l2) all = OfV4l2();
  if (sources.pipewire) {
    for (Device& device : sources.pipewire->Cameras()) {
      all.push_back(std::move(device));
    }
  } else if (sources.portal_unopened) {
    Device device;
    device.id = kPortalCamera;
    device.name = "Camera";
    device.facing = ZX_CAMERA_FACING_MESSAGE_FRONT;
    all.push_back(std::move(device));
  }
  return all;
}

std::vector<Device> OfV4l2() {
  std::vector<std::string> names;
  if (DIR* dir = opendir("/sys/class/video4linux")) {
    while (const dirent* entry = readdir(dir)) {
      if (std::strncmp(entry->d_name, "video", 5) == 0) {
        names.emplace_back(entry->d_name);
      }
    }
    closedir(dir);
  }
  std::sort(names.begin(), names.end(),
            [](auto& a, auto& b) { return NumberOf(a) < NumberOf(b); });
  std::vector<Device> all;
  std::map<std::string, int> seen;  // Nodes of each connection.
  for (const std::string& name : names) {
    const std::string path = "/dev/" + name;
    const int fd = open(path.c_str(), O_RDWR | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0 && errno != EACCES && errno != EPERM) continue;
    Device device;
    device.path = path;
    std::string bus;
    if (fd >= 0) {
      v4l2_capability capability = {};
      if (Ioctl(fd, VIDIOC_QUERYCAP, &capability) != 0) {
        close(fd);
        continue;
      }
      const uint32_t caps = (capability.capabilities & V4L2_CAP_DEVICE_CAPS)
                                ? capability.device_caps
                                : capability.capabilities;
      // Those of sensors that libcamera drives come through PipeWire.
      if (!IsCameraNode(caps)) {
        close(fd);
        continue;
      }
      const bool single = (caps & V4L2_CAP_VIDEO_CAPTURE) != 0;
      device.multiplanar = !single;
      device.name = reinterpret_cast<const char*>(capability.card);
      bus = reinterpret_cast<const char*>(capability.bus_info);
      device.formats =
          FormatsOf(fd, single ? V4L2_BUF_TYPE_VIDEO_CAPTURE
                               : V4L2_BUF_TYPE_VIDEO_CAPTURE_MPLANE);
      close(fd);
    } else {
      // Not ours to open: shown, and refused when opened.
      device.opening = errno;
      device.name = ReadLine("/sys/class/video4linux/" + name + "/name");
      bus = name;
    }
    if (device.name.empty()) device.name = name;
    // A camera with two capturing nodes has the same connection for both.
    const int index = seen[bus]++;
    // One that gives nothing the plugin reads, as the infrared one of a
    // camera for faces: still counted, which keeps the ids of the others.
    if (fd >= 0 && device.formats.empty()) continue;
    device.id = index == 0 ? bus : bus + "#" + std::to_string(index);
    device.facing = FacingOfNode(name);
    all.push_back(std::move(device));
  }
  return all;
}

std::optional<CameraError> Choose(const Sources& sources,
                                  const ZxCameraFacingMessage* facing,
                                  const char* id, Device* chosen) {
  std::vector<Device> all = All(sources);
  // The one that stood for those of the portal: now the one it gives first.
  if (id != nullptr && std::strcmp(id, kPortalCamera) == 0) id = nullptr;
  if (id != nullptr) {
    for (Device& device : all) {
      if (device.id == id) {
        *chosen = std::move(device);
        return std::nullopt;
      }
    }
    return CameraError{ZX_CAMERA_ERROR_MESSAGE_NOT_FOUND,
                       std::string("There is no camera ") + id + "."};
  }
  if (all.empty()) {
    return CameraError{ZX_CAMERA_ERROR_MESSAGE_NOT_FOUND,
                       "There is no camera."};
  }
  for (Device& device : all) {
    if (facing != nullptr && device.facing == *facing) {
      *chosen = std::move(device);
      return std::nullopt;
    }
  }
  *chosen = std::move(all.front());
  return std::nullopt;
}

ZxCameraDeviceMessage* Message(const Device& device) {
  // One mode for each size, the largest first.
  struct Mode {
    int width;
    int height;
    double min_rate;
    double max_rate;
  };
  std::vector<Mode> modes;
  for (const Format& format : device.formats) {
    double low = format.rates.front().min, high = format.rates.front().max;
    for (const RateRange& range : format.rates) {
      low = std::min(low, range.min);
      high = std::max(high, range.max);
    }
    const auto same = std::find_if(modes.begin(), modes.end(), [&](auto& m) {
      return m.width == format.width && m.height == format.height;
    });
    if (same != modes.end()) {
      same->min_rate = std::min(same->min_rate, low);
      same->max_rate = std::max(same->max_rate, high);
    } else {
      modes.push_back(Mode{format.width, format.height, low, high});
    }
  }
  std::stable_sort(modes.begin(), modes.end(), [](auto& a, auto& b) {
    return a.width * a.height > b.width * b.height;
  });
  g_autoptr(FlValue) list = fl_value_new_list();
  for (const Mode& mode : modes) {
    g_autoptr(ZxCameraModeMessage) message = zx_camera_mode_message_new(
        mode.width, mode.height, mode.min_rate, mode.max_rate);
    fl_value_append_take(
        list, fl_value_new_custom_object(zx_camera_mode_message_type_id,
                                         G_OBJECT(message)));
  }
  g_autoptr(FlValue) zooms = fl_value_new_list();
  fl_value_append_take(zooms, fl_value_new_float(1));
  // Webcams have no zoom, torch or exposure that mean the same everywhere.
  return zx_camera_device_message_new(device.id.c_str(), device.name.c_str(),
                                      device.facing, list, 1, 1, zooms, FALSE,
                                      FALSE, FALSE, 0, 0);
}

std::vector<ModeCandidate> Candidates(const Device& device) {
  std::vector<ModeCandidate> candidates;
  for (const Format& format : device.formats) {
    candidates.push_back(
        ModeCandidate{format.width, format.height, format.rates, format.work});
  }
  return candidates;
}

}  // namespace devices

DeviceWatcher::DeviceWatcher(std::function<void()> on_change)
    : on_change_(std::move(on_change)) {
  inotify_ = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
  stop_ = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
  if (inotify_ < 0 || stop_ < 0 ||
      inotify_add_watch(inotify_, "/dev", IN_CREATE | IN_DELETE | IN_ATTRIB) <
          0) {
    return;
  }
  thread_ = std::thread([this] { Run(); });
}

DeviceWatcher::~DeviceWatcher() {
  if (thread_.joinable()) {
    const uint64_t one = 1;
    (void)!write(stop_, &one, sizeof one);
    thread_.join();
  }
  if (inotify_ >= 0) close(inotify_);
  if (stop_ >= 0) close(stop_);
}

void DeviceWatcher::Run() {
  alignas(inotify_event) char buffer[4096];
  pollfd fds[2] = {{inotify_, POLLIN, 0}, {stop_, POLLIN, 0}};
  while (true) {
    if (poll(fds, 2, -1) < 0) {
      if (errno == EINTR) continue;
      return;
    }
    if (fds[1].revents != 0) return;
    bool changed = false;
    ssize_t length;
    while ((length = read(inotify_, buffer, sizeof buffer)) > 0) {
      for (char* at = buffer; at < buffer + length;) {
        const auto* event = reinterpret_cast<const inotify_event*>(at);
        // Created, removed, or given to the user by udev after it came.
        if (event->len > 0 && std::strncmp(event->name, "video", 5) == 0) {
          changed = true;
        }
        at += sizeof(inotify_event) + event->len;
      }
    }
    if (changed) on_change_();
  }
}

}  // namespace zx_camera
