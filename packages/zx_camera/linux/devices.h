#ifndef ZX_CAMERA_DEVICES_H_
#define ZX_CAMERA_DEVICES_H_

#include <cstdint>
#include <functional>
#include <optional>
#include <string>
#include <thread>
#include <vector>

#include "camera_error.h"
#include "messages.g.h"
#include "mode_choice.h"

namespace zx_camera {

/// A format of a camera: a pixel format of V4L2 at one size, with the rates it
/// has there.
struct Format {
  uint32_t pixel_format;
  int width;
  int height;
  std::vector<RateRange> rates;
  /// As in ModeCandidate.
  int work;
};

/// A camera of the computer: a video device that captures.
struct Device {
  /// What Dart knows it by: where it is connected, which stays the same while
  /// it is connected again to the same port.
  std::string id;
  std::string name;
  /// Its node, /dev/video0: another one each time it is connected.
  std::string path;
  ZxCameraFacingMessage facing;
  /// Whether it captures in planes of memory of their own: those of
  /// V4L2_CAP_VIDEO_CAPTURE_MPLANE.
  bool multiplanar = false;
  /// Empty if it could not be opened to read them, as `opening` (errno) tells.
  std::vector<Format> formats;
  int opening = 0;
};

/// The cameras of the computer. On the queue of the cameras.
namespace devices {

/// In the order of their nodes: the first is the one apps take by default.
/// Not those that give no frames the plugin reads, as infrared ones.
std::vector<Device> All();

/// The one that was asked for: by its id, or the first one facing the way
/// asked for, or the first.
std::optional<CameraError> Choose(const ZxCameraFacingMessage* facing,
                                  const char* id, Device* chosen);

/// As Dart knows it.
ZxCameraDeviceMessage* Message(const Device& device);

/// Its formats, for the choice of one.
std::vector<ModeCandidate> Candidates(const Device& device);

/// Facing, from what sysfs says of the USB device: whether it is part of the
/// computer ("fixed"), and the panel it is on.
ZxCameraFacingMessage FacingOf(const std::string& removable,
                               const std::string& panel);

}  // namespace devices

/// Tells when a camera is connected or disconnected: when video nodes come and
/// go in /dev. On a thread of its own.
class DeviceWatcher {
 public:
  explicit DeviceWatcher(std::function<void()> on_change);
  ~DeviceWatcher();

  DeviceWatcher(const DeviceWatcher&) = delete;
  DeviceWatcher& operator=(const DeviceWatcher&) = delete;

 private:
  void Run();

  std::function<void()> on_change_;
  int inotify_ = -1;
  int stop_ = -1;
  std::thread thread_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_DEVICES_H_
