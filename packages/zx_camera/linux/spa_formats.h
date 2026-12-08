#ifndef ZX_CAMERA_SPA_FORMATS_H_
#define ZX_CAMERA_SPA_FORMATS_H_

#include <spa/pod/builder.h>
#include <spa/pod/pod.h>

#include <cstdint>
#include <string>
#include <vector>

#include "mode_choice.h"
#include "pixels.h"

namespace zx_camera {

/// The pixel format of V4L2 that a video format of SPA is laid out as: 0 for
/// one the plugin does not read. MJPEG is a media subtype of its own.
uint32_t FourccOfSpa(uint32_t media_subtype, uint32_t video_format);

/// The same format in planes of memory of their own, as NV12M of NV12: what a
/// buffer of PipeWire with a data for each plane holds. 0 if there is none.
uint32_t InPlanesOf(uint32_t pixel_format);

/// The formats that an EnumFormat param of a node offers and the plugin reads,
/// added to `formats`: one for each pixel format and size.
void ReadEnumFormat(const spa_pod* param, std::vector<Format>* formats);

/// The param of a format to ask a node for: `format` at about `rate` frames a
/// second. Null if the builder has no room.
const spa_pod* BuildFormat(spa_pod_builder* builder, const Format& format,
                           double rate);

/// The pixel format, size and colors of the frames of a Format param that a
/// stream got. The strides come with the buffers. False if it is not one the
/// plugin reads.
bool ReadFormat(const spa_pod* param, Layout* layout);

/// The errno that an error of a stream of PipeWire stands for.
int ErrnoOfPipeWire(const char* error);

/// Whether a camera of libcamera is one of USB, as its id tells: those are
/// read through V4L2.
bool IsLibcameraUvc(const std::string& path);

}  // namespace zx_camera

#endif  // ZX_CAMERA_SPA_FORMATS_H_
