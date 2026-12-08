#ifndef ZX_CAMERA_FRAME_OUTPUT_H_
#define ZX_CAMERA_FRAME_OUTPUT_H_

#include <linux/videodev2.h>

#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <thread>

#include "core.h"
#include "devices.h"
#include "pixels.h"
#include "preview_texture.h"

namespace zx_camera {

class Stream;

/// Turns a camera on and off, and passes its frames to the core and to the
/// preview: those of V4L2, in buffers of the driver. Frames the core reads as
/// they are go to it in those buffers; packed YUV, RGB and MJPEG are turned
/// into NV12, RGBA and I420 first. Everything is called on the queue of the
/// cameras, unless it says otherwise.
class FrameOutput {
 public:
  /// What happens to the frames. On the thread of frames.
  struct Listener {
    /// The core does not want frames any more.
    std::function<void()> on_disposed;
  };

  FrameOutput(const Core* core, zxc_session* session,
              std::shared_ptr<PreviewTexture> texture, bool mirrored,
              Listener listener);
  ~FrameOutput();

  FrameOutput(const FrameOutput&) = delete;
  FrameOutput& operator=(const FrameOutput&) = delete;

  /// Turns the camera on in `format`, `rate` frames a second. On the thread of
  /// frames, `on_first` is called once when a frame comes, and `on_error` with
  /// errno if the camera stops giving them. Returns 0, or errno with the camera
  /// off and `doing` telling what failed. The size of the frames goes to
  /// `width` and `height`: the driver may give another than the one asked for.
  int Start(const Device& device, const Format& format, double rate,
            std::function<void()> on_first,
            std::function<void(int error)> on_error, std::string* doing,
            int32_t* width, int32_t* height);

  /// Turns the camera off, which other apps may then have; the preview keeps
  /// the last frame.
  void Stop();

  /// The last call: the core gets nothing any more.
  void End();

  /// Whether a task wants frames: only then they go to the core.
  void Want(bool wanted);

 private:
  /// On the thread of frames, until `stop` tells.
  void Run(std::shared_ptr<Stream> stream, int stop, Layout layout);
  void Deliver(const std::shared_ptr<Stream>& stream, const v4l2_buffer& buffer,
               const Bytes* bytes, int count, const Layout& layout);
  void Fail(int error);

  const Core* const core_;
  zxc_session* const session_;
  const std::shared_ptr<PreviewTexture> texture_;
  const bool mirrored_;
  const Listener listener_;

  // Of the queue of the cameras.
  std::shared_ptr<Stream> stream_;
  std::thread thread_;
  int stop_ = -1;
  bool core_started_ = false;
  bool ended_ = false;

  // Of the thread of frames, set before it starts.
  int unreadable_ = 0;

  // Shared with the thread of frames.
  std::mutex lock_;
  bool on_ = false;
  bool wanted_ = true;
  bool disposed_ = false;
  std::function<void()> on_first_;
  std::function<void(int error)> on_error_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_FRAME_OUTPUT_H_
