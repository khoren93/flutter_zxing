#ifndef ZX_CAMERA_FRAME_OUTPUT_H_
#define ZX_CAMERA_FRAME_OUTPUT_H_

#include <mfidl.h>
#include <mfreadwrite.h>
#include <wrl/client.h>

#include <functional>
#include <memory>
#include <mutex>
#include <string>

#include "core.h"
#include "devices.h"
#include "preview_texture.h"

namespace zx_camera {

class ReaderCallback;

/// Turns a camera on and off, and passes its frames to the core and to the
/// preview: those of a reader of Media Foundation, in NV12. Everything is
/// called on the queue of the cameras, unless it says otherwise.
class FrameOutput {
 public:
  /// What happens to the frames. On the thread of frames.
  struct Listener {
    std::function<void(int32_t width, int32_t height)> on_size;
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
  /// frames, `on_first` is called once when a frame comes, and `on_error` if
  /// the camera stops giving them. On failure the camera is off, and `doing`
  /// tells what failed.
  HRESULT Start(const Device& device, const Format& format, double rate,
                std::function<void()> on_first,
                std::function<void(HRESULT result)> on_error,
                std::string* doing);

  /// Turns the camera off; the preview keeps the last frame.
  void Stop();

  /// The last call: the core gets nothing any more.
  void End();

  /// Whether a task wants frames: only then they go to the core.
  void Want(bool wanted);

  /// Of the reader, on the thread of frames.
  void OnSample(HRESULT result, DWORD flags, IMFSample* sample);
  void OnEvent(IMFMediaEvent* event);

 private:
  /// The frames the reader gives.
  struct Layout {
    int32_t width = 0;
    int32_t height = 0;
    /// Rows of luma in a buffer, and where the picture is in them.
    int32_t buffer_height = 0;
    int32_t x = 0;
    int32_t y = 0;
    int64_t stride = 0;
    int32_t matrix = 0;
    bool full_range = false;
  };

  HRESULT ReadLayout(IMFSourceReader* reader, Layout* layout);
  void Deliver(IMFSample* sample, const Layout& layout);
  void Fail(HRESULT result);
  void TearDown();

  const Core* const core_;
  zxc_session* const session_;
  const std::shared_ptr<PreviewTexture> texture_;
  const bool mirrored_;
  const Listener listener_;

  // Of the queue of the cameras.
  Microsoft::WRL::ComPtr<IMFMediaSource> source_;
  Microsoft::WRL::ComPtr<ReaderCallback> callback_;
  bool core_started_ = false;
  bool ended_ = false;

  // Shared with the thread of frames.
  std::mutex lock_;
  Microsoft::WRL::ComPtr<IMFSourceReader> reader_;
  bool on_ = false;
  bool wanted_ = true;
  bool disposed_ = false;
  bool refusal_told_ = false;
  Layout layout_;
  std::function<void()> on_first_;
  std::function<void(HRESULT result)> on_error_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_FRAME_OUTPUT_H_
