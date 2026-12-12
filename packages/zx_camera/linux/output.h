#ifndef ZX_CAMERA_OUTPUT_H_
#define ZX_CAMERA_OUTPUT_H_

#include <cstdint>
#include <functional>
#include <memory>
#include <mutex>
#include <string>

#include "core.h"
#include "devices.h"
#include "preview_texture.h"

namespace zx_camera {

/// Turns a camera on and off, and passes its frames to the core and to the
/// preview: of V4L2 (FrameOutput) or PipeWire (PipeWireOutput). Everything is
/// called on the queue of the cameras.
class Output {
 public:
  /// What happens to the frames. On the thread of frames.
  struct Listener {
    /// The core does not want frames any more.
    std::function<void()> on_disposed;
  };

  virtual ~Output() = default;

  /// Turns the camera on in `format`, `rate` frames a second. On the thread of
  /// frames, `on_first` is called once when a frame comes, and `on_error` with
  /// errno if the camera stops giving them. Returns 0, or errno with the camera
  /// off and `doing` telling what failed. The size of the frames goes to
  /// `width` and `height`: the driver may give another than the one asked for.
  virtual int Start(const Device& device, const Format& format, double rate,
                    std::function<void()> on_first,
                    std::function<void(int error)> on_error, std::string* doing,
                    int32_t* width, int32_t* height) = 0;

  /// Turns the camera off, which other apps may then have; the preview keeps
  /// the last frame.
  virtual void Stop() = 0;

  /// The last call: the core gets nothing any more.
  virtual void End() = 0;

  /// Whether a task wants frames: only then they go to the core.
  virtual void Want(bool wanted) = 0;
};

/// Where the frames of an output go: the preview and the core, and what is
/// told of them. Shared by the outputs.
class FrameSink {
 public:
  /// The most frames that the tasks of an app hold.
  static constexpr int32_t kMaxFrames = 4;

  FrameSink(const Core* core, zxc_session* session,
            std::shared_ptr<PreviewTexture> texture, bool mirrored,
            Output::Listener listener);

  FrameSink(const FrameSink&) = delete;
  FrameSink& operator=(const FrameSink&) = delete;

  const Core* core() const { return core_; }
  bool has_preview() const { return texture_ != nullptr; }

  // Of the queue of the cameras.

  /// Before the frames of a start come: the core takes them from then on.
  /// Tasks hold no more than `max_frames` of them.
  void Arm(std::function<void()> on_first,
           std::function<void(int error)> on_error,
           int32_t max_frames = kMaxFrames);
  /// Before they stop: nothing is told of them any more.
  void Silence();
  /// After they stopped coming.
  void Disarm();
  void End();
  void Want(bool wanted);

  // Of the thread of frames.

  /// Whether the core wants this frame.
  bool ForCore();

  /// A frame that cannot be read: told in the log when it goes on.
  void Unreadable();

  /// A frame for the preview and, if `for_core`, for the core, which lets go
  /// of `buffer` by `release`; otherwise it is let go of here.
  void Hand(zxc_frame* frame, bool for_core, void (*release)(void*),
            void* buffer);

  /// The camera stopped giving frames: `on_error`, once.
  void Fail(int error);

 private:
  const Core* const core_;
  zxc_session* const session_;
  const std::shared_ptr<PreviewTexture> texture_;
  const bool mirrored_;
  const Output::Listener listener_;

  // Of the queue.
  bool core_started_ = false;
  bool ended_ = false;

  // Of the thread of frames.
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

#endif  // ZX_CAMERA_OUTPUT_H_
