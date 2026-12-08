#ifndef ZX_CAMERA_DEVICES_H_
#define ZX_CAMERA_DEVICES_H_

#include <cstdint>
#include <functional>
#include <memory>
#include <optional>
#include <string>
#include <thread>
#include <vector>

#include "camera_error.h"
#include "messages.g.h"
#include "mode_choice.h"

namespace zx_camera {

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
  /// Of a camera of PipeWire: the name of its node. Empty for one of V4L2.
  std::string node;
  /// Empty if it could not be opened to read them, as `opening` (errno) tells.
  std::vector<Format> formats;
  int opening = 0;
};

class PipeWire;

/// Where the cameras come from.
struct Sources {
  /// Those of V4L2: not in the sandbox of the portal.
  bool v4l2 = true;
  /// Those of PipeWire, if it is connected: all of them through the portal,
  /// otherwise those that only libcamera drives.
  std::shared_ptr<PipeWire> pipewire;
  /// The portal has cameras that the app may not have yet: one stands for
  /// them, as a page of a browser has one before it may have the cameras.
  bool portal_unopened = false;
};

/// The id of the camera that stands for those of the portal.
extern const char kPortalCamera[];

/// The cameras of the computer. On the queue of the cameras.
namespace devices {

/// Those of V4L2 in the order of their nodes, then those of PipeWire, the
/// session's default first: the first is the one apps take by default. Not
/// those that give no frames the plugin reads, as infrared ones.
std::vector<Device> All(const Sources& sources);

/// Those of V4L2 only.
std::vector<Device> OfV4l2();

/// The one that was asked for: by its id, or the first one facing the way
/// asked for, or the first.
std::optional<CameraError> Choose(const Sources& sources,
                                  const ZxCameraFacingMessage* facing,
                                  const char* id, Device* chosen);

/// As Dart knows it.
ZxCameraDeviceMessage* Message(const Device& device);

/// Its formats, for the choice of one.
std::vector<ModeCandidate> Candidates(const Device& device);

/// Facing, from what sysfs says of the USB device: whether it is part of the
/// computer ("fixed"), and the panel it is on.
ZxCameraFacingMessage FacingOf(const std::string& removable,
                               const std::string& panel);

/// Facing of the camera of a video node, "video0", as sysfs tells.
ZxCameraFacingMessage FacingOfNode(const std::string& name);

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
