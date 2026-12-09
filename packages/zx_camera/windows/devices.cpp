// clang-format off
#include <windows.h>
#include <initguid.h>
#include <devpkey.h>
// clang-format on

#include "devices.h"

#include <mfapi.h>
#include <mfidl.h>
#include <wrl/client.h>

#include <algorithm>
#include <cwchar>
#include <cwctype>
#include <map>

using Microsoft::WRL::ComPtr;

namespace zx_camera {

namespace {

// The classes of devices that cameras are in: KSCATEGORY_VIDEO_CAMERA, and
// KSCATEGORY_VIDEO of older drivers.
constexpr GUID kVideoCameras = {
    0xE5323777,
    0xF976,
    0x4F5B,
    {0x9B, 0x55, 0xB9, 0x46, 0x99, 0xC4, 0x6E, 0x44}};
constexpr GUID kVideo = {0x6994AD05,
                         0x93EF,
                         0x11D0,
                         {0xA3, 0xCC, 0x00, 0xA0, 0xC9, 0x22, 0x31, 0x96}};

/// Formats read before, by link: reading them opens the camera.
std::map<std::wstring, std::vector<Format>>& KnownFormats() {
  static std::map<std::wstring, std::vector<Format>> known;
  return known;
}

std::wstring Lower(std::wstring text) {
  std::transform(text.begin(), text.end(), text.begin(), towlower);
  return text;
}

/// -1 if the format cannot be turned into NV12 by the reader.
int WorkOf(const GUID& subtype) {
  if (subtype == MFVideoFormat_NV12) return 0;
  if (subtype == MFVideoFormat_YUY2 || subtype == MFVideoFormat_UYVY ||
      subtype == MFVideoFormat_I420 || subtype == MFVideoFormat_IYUV ||
      subtype == MFVideoFormat_YV12 || subtype == MFVideoFormat_RGB24 ||
      subtype == MFVideoFormat_RGB32) {
    return 1;
  }
  if (subtype == MFVideoFormat_MJPG) return 2;
  return -1;
}

double RateOf(UINT32 numerator, UINT32 denominator) {
  return denominator == 0 ? 0 : static_cast<double>(numerator) / denominator;
}

}  // namespace

namespace devices {

bool DescribeFormat(IMFMediaType* type, Format* format) {
  UINT32 width = 0, height = 0, numerator = 0, denominator = 0;
  if (FAILED(type->GetGUID(MF_MT_SUBTYPE, &format->subtype)) ||
      FAILED(MFGetAttributeSize(type, MF_MT_FRAME_SIZE, &width, &height)) ||
      FAILED(MFGetAttributeRatio(type, MF_MT_FRAME_RATE, &numerator,
                                 &denominator)) ||
      width == 0 || height == 0 || RateOf(numerator, denominator) <= 0) {
    return false;
  }
  format->work = WorkOf(format->subtype);
  if (format->work < 0) return false;
  format->width = static_cast<int>(width);
  format->height = static_cast<int>(height);
  format->rate_numerator = numerator;
  format->rate_denominator = denominator;
  format->min_rate = format->max_rate = RateOf(numerator, denominator);
  UINT32 n = 0, d = 0;
  if (SUCCEEDED(
          MFGetAttributeRatio(type, MF_MT_FRAME_RATE_RANGE_MIN, &n, &d)) &&
      RateOf(n, d) > 0) {
    format->min_rate = std::min(format->min_rate, RateOf(n, d));
  }
  if (SUCCEEDED(
          MFGetAttributeRatio(type, MF_MT_FRAME_RATE_RANGE_MAX, &n, &d))) {
    format->max_rate = std::max(format->max_rate, RateOf(n, d));
  }
  return true;
}

}  // namespace devices

namespace {

/// Those of its first video stream, which the reader reads.
HRESULT ReadFormats(IMFActivate* activate, std::vector<Format>* formats) {
  ComPtr<IMFMediaSource> source;
  HRESULT result = activate->ActivateObject(IID_PPV_ARGS(&source));
  if (FAILED(result)) return result;
  ComPtr<IMFPresentationDescriptor> presentation;
  DWORD streams = 0;
  result = source->CreatePresentationDescriptor(&presentation);
  if (SUCCEEDED(result))
    result = presentation->GetStreamDescriptorCount(&streams);
  for (DWORD i = 0; SUCCEEDED(result) && i < streams; i++) {
    BOOL selected = FALSE;
    ComPtr<IMFStreamDescriptor> stream;
    ComPtr<IMFMediaTypeHandler> handler;
    GUID major = {};
    if (FAILED(
            presentation->GetStreamDescriptorByIndex(i, &selected, &stream)) ||
        FAILED(stream->GetMediaTypeHandler(&handler)) ||
        FAILED(handler->GetMajorType(&major)) || major != MFMediaType_Video) {
      continue;
    }
    DWORD count = 0;
    handler->GetMediaTypeCount(&count);
    for (DWORD j = 0; j < count; j++) {
      ComPtr<IMFMediaType> type;
      Format format;
      if (SUCCEEDED(handler->GetMediaTypeByIndex(j, &type)) &&
          devices::DescribeFormat(type.Get(), &format)) {
        formats->push_back(format);
      }
    }
    break;
  }
  source->Shutdown();
  activate->ShutdownObject();
  return result;
}

DEVINST NodeOf(const std::wstring& link) {
  wchar_t instance[MAX_DEVICE_ID_LEN] = {};
  ULONG size = sizeof instance;
  DEVPROPTYPE type = 0;
  DEVINST node = 0;
  if (CM_Get_Device_Interface_PropertyW(
          link.c_str(), &DEVPKEY_Device_InstanceId, &type,
          reinterpret_cast<PBYTE>(instance), &size, 0) != CR_SUCCESS ||
      CM_Locate_DevNodeW(&node, instance, CM_LOCATE_DEVNODE_NORMAL) !=
          CR_SUCCESS) {
    return 0;
  }
  return node;
}

/// The panel of the computer it is on, from its ACPI _PLD: 4 is the front,
/// 5 the back. -1 if it does not say.
int PanelOf(DEVINST node) {
  BYTE place[64] = {};
  ULONG size = sizeof place;
  DEVPROPTYPE type = 0;
  if (CM_Get_DevNode_PropertyW(node, &DEVPKEY_Device_PhysicalDeviceLocation,
                               &type, place, &size, 0) != CR_SUCCESS ||
      size < 9) {
    return -1;
  }
  return (place[8] >> 3) & 7;
}

/// Whether the camera is made by a program: a driver of its own, as of an app
/// that sends the camera of a phone, or a virtual camera of Windows. Windows
/// counts it as part of the computer, which it is not.
bool IsVirtual(DEVINST node) {
  wchar_t id[MAX_DEVICE_ID_LEN] = {};
  if (CM_Get_Device_IDW(node, id, MAX_DEVICE_ID_LEN, 0) != CR_SUCCESS) {
    return false;
  }
  return _wcsnicmp(id, L"ROOT\\", 5) == 0 ||
         _wcsnicmp(id, L"SWD\\VCAMDEVAPI\\", 15) == 0;
}

/// A camera that is part of the computer looks at the user, unless its place
/// says it is on the back. The others, connected to it or made by a program,
/// are external.
FacingMessage FacingOf(const std::wstring& link) {
  const DEVINST node = NodeOf(link);
  DEVPROP_BOOLEAN internal = DEVPROP_FALSE;
  ULONG size = sizeof internal;
  DEVPROPTYPE type = 0;
  if (node == 0 || IsVirtual(node) ||
      CM_Get_DevNode_PropertyW(node, &DEVPKEY_Device_InLocalMachineContainer,
                               &type, reinterpret_cast<PBYTE>(&internal), &size,
                               0) != CR_SUCCESS ||
      internal != DEVPROP_TRUE) {
    return FacingMessage::kExternal;
  }
  int panel = PanelOf(node);
  DEVINST parent = 0;
  // A camera of several functions has its place on the device they are of.
  if (panel < 0 && CM_Get_Parent(&parent, node, 0) == CR_SUCCESS) {
    panel = PanelOf(parent);
  }
  return panel == 5 ? FacingMessage::kBack : FacingMessage::kFront;
}

std::wstring StringOf(IMFActivate* activate, const GUID& key) {
  wchar_t* value = nullptr;
  UINT32 length = 0;
  if (FAILED(activate->GetAllocatedString(key, &value, &length))) return {};
  std::wstring text(value, length);
  CoTaskMemFree(value);
  return text;
}

}  // namespace

namespace devices {

std::vector<Device> All() {
  std::vector<Device> found;
  ComPtr<IMFAttributes> attributes;
  IMFActivate** activates = nullptr;
  UINT32 count = 0;
  if (FAILED(MFCreateAttributes(&attributes, 1)) ||
      FAILED(attributes->SetGUID(
          MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE,
          MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE_VIDCAP_GUID)) ||
      FAILED(MFEnumDeviceSources(attributes.Get(), &activates, &count))) {
    return found;
  }
  auto& known = KnownFormats();
  std::map<std::wstring, std::vector<Format>> still;
  for (UINT32 i = 0; i < count; i++) {
    Device device;
    device.link = StringOf(
        activates[i], MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE_VIDCAP_SYMBOLIC_LINK);
    device.name =
        Utf8(StringOf(activates[i], MF_DEVSOURCE_ATTRIBUTE_FRIENDLY_NAME));
    if (!device.link.empty()) {
      const std::wstring key = Lower(device.link);
      const auto before = known.find(key);
      if (before != known.end()) {
        device.formats = before->second;
      } else {
        device.opening = ReadFormats(activates[i], &device.formats);
      }
      device.facing = FacingOf(device.link);
      if (!device.formats.empty()) still[key] = device.formats;
      found.push_back(std::move(device));
    }
    activates[i]->Release();
  }
  CoTaskMemFree(activates);
  // Of those that are gone, nothing is kept: one connected again may be
  // another one.
  known = std::move(still);
  return found;
}

bool IsSame(const std::wstring& link, const std::wstring& other) {
  return _wcsicmp(link.c_str(), other.c_str()) == 0;
}

std::optional<CameraError> Choose(const FacingMessage* facing,
                                  const std::string* id, Device* chosen) {
  std::vector<Device> all = All();
  if (id != nullptr) {
    const std::wstring link = Wide(*id);
    for (Device& device : all) {
      if (IsSame(device.link, link)) {
        *chosen = std::move(device);
        return std::nullopt;
      }
    }
    return CameraError{ErrorMessage::kNotFound,
                       "There is no camera " + *id + "."};
  }
  if (all.empty()) {
    return CameraError{ErrorMessage::kNotFound, "There is no camera."};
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

DeviceMessage Message(const Device& device) {
  // One mode for each size, the largest first.
  std::vector<ModeMessage> modes;
  for (const Format& format : device.formats) {
    const auto same = std::find_if(modes.begin(), modes.end(), [&](auto& mode) {
      return mode.width() == format.width && mode.height() == format.height;
    });
    if (same != modes.end()) {
      same->set_min_frame_rate(
          std::min(same->min_frame_rate(), format.min_rate));
      same->set_max_frame_rate(
          std::max(same->max_frame_rate(), format.max_rate));
    } else {
      modes.emplace_back(format.width, format.height, format.min_rate,
                         format.max_rate);
    }
  }
  std::stable_sort(modes.begin(), modes.end(), [](auto& a, auto& b) {
    return a.width() * a.height() > b.width() * b.height();
  });
  flutter::EncodableList list;
  for (const ModeMessage& mode : modes) {
    list.push_back(flutter::CustomEncodableValue(mode));
  }
  // Webcams have no zoom, torch or exposure that mean the same everywhere.
  return DeviceMessage(device.id(), device.name, device.facing, list, 1, 1,
                       flutter::EncodableList{flutter::EncodableValue(1.0)},
                       false, false, false, 0, 0);
}

std::vector<ModeCandidate> Candidates(const Device& device) {
  std::vector<ModeCandidate> candidates;
  for (const Format& format : device.formats) {
    candidates.push_back(
        ModeCandidate{format.width,
                      format.height,
                      {RateRange{format.min_rate, format.max_rate}},
                      format.work});
  }
  return candidates;
}

}  // namespace devices

DeviceWatcher::DeviceWatcher(std::function<void()> on_change)
    : on_change_(std::move(on_change)) {
  for (const GUID& category : {kVideoCameras, kVideo}) {
    CM_NOTIFY_FILTER filter = {};
    filter.cbSize = sizeof filter;
    filter.FilterType = CM_NOTIFY_FILTER_TYPE_DEVICEINTERFACE;
    filter.u.DeviceInterface.ClassGuid = category;
    HCMNOTIFICATION notification = nullptr;
    if (CM_Register_Notification(&filter, this, Notify, &notification) ==
        CR_SUCCESS) {
      notifications_.push_back(notification);
    }
  }
}

DeviceWatcher::~DeviceWatcher() {
  // Waits for a notification that is being handled.
  for (HCMNOTIFICATION notification : notifications_) {
    CM_Unregister_Notification(notification);
  }
}

DWORD CALLBACK DeviceWatcher::Notify(HCMNOTIFICATION notification,
                                     PVOID context, CM_NOTIFY_ACTION action,
                                     PCM_NOTIFY_EVENT_DATA data, DWORD size) {
  if (action == CM_NOTIFY_ACTION_DEVICEINTERFACEARRIVAL ||
      action == CM_NOTIFY_ACTION_DEVICEINTERFACEREMOVAL) {
    static_cast<DeviceWatcher*>(context)->on_change_();
  }
  return ERROR_SUCCESS;
}

}  // namespace zx_camera
