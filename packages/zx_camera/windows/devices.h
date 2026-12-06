#ifndef ZX_CAMERA_DEVICES_H_
#define ZX_CAMERA_DEVICES_H_

// clang-format off
#include <windows.h>
// clang-format on

#include <cfgmgr32.h>
#include <mfobjects.h>

#include <functional>
#include <optional>
#include <string>
#include <vector>

#include "camera_error.h"
#include "messages.g.h"
#include "mode_choice.h"

namespace zx_camera {

/// A format of a camera: a native media type of its first video stream.
struct Format {
  GUID subtype;
  int width;
  int height;
  /// The rate it is set to, as Media Foundation has it.
  UINT32 rate_numerator;
  UINT32 rate_denominator;
  /// Frames per second.
  double min_rate;
  double max_rate;
  /// As in ModeCandidate.
  int work;
};

/// A camera of the computer.
struct Device {
  /// Its symbolic link, which Dart knows as its id.
  std::wstring link;
  std::string name;
  FacingMessage facing;
  /// Empty if it could not be opened to read them, as `opening` tells.
  std::vector<Format> formats;
  HRESULT opening = S_OK;

  std::string id() const { return Utf8(link); }
};

/// The cameras of the computer. On the queue of the cameras.
namespace devices {

/// In the order of the system, whose first is the one apps take by default.
std::vector<Device> All();

/// Of a native media type; false if the reader cannot make NV12 of it.
bool DescribeFormat(IMFMediaType* type, Format* format);

/// The one that was asked for: by its id, or the first one facing the way
/// asked for, or the first.
std::optional<CameraError> Choose(const FacingMessage* facing,
                                  const std::string* id, Device* chosen);

bool IsSame(const std::wstring& link, const std::wstring& other);

/// As Dart knows it.
DeviceMessage Message(const Device& device);

/// Its formats, for the choice of one.
std::vector<ModeCandidate> Candidates(const Device& device);

}  // namespace devices

/// Tells when a camera is connected or disconnected, on a thread of the
/// system.
class DeviceWatcher {
 public:
  explicit DeviceWatcher(std::function<void()> on_change);
  ~DeviceWatcher();

  DeviceWatcher(const DeviceWatcher&) = delete;
  DeviceWatcher& operator=(const DeviceWatcher&) = delete;

 private:
  static DWORD CALLBACK Notify(HCMNOTIFICATION notification, PVOID context,
                               CM_NOTIFY_ACTION action,
                               PCM_NOTIFY_EVENT_DATA data, DWORD size);

  std::function<void()> on_change_;
  std::vector<HCMNOTIFICATION> notifications_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_DEVICES_H_
