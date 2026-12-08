#ifndef ZX_CAMERA_FRAME_OUTPUT_H_
#define ZX_CAMERA_FRAME_OUTPUT_H_

#include <linux/videodev2.h>

#include <memory>
#include <string>
#include <thread>

#include "output.h"
#include "pixels.h"

namespace zx_camera {

class Stream;

/// The output of a camera of V4L2, in buffers of the driver. Frames the core
/// reads as they are go to it in those buffers; packed YUV, RGB and MJPEG are
/// turned into NV12, RGBA and I420 first.
class FrameOutput : public Output {
 public:
  FrameOutput(const Core* core, zxc_session* session,
              std::shared_ptr<PreviewTexture> texture, bool mirrored,
              Listener listener);
  ~FrameOutput() override;

  FrameOutput(const FrameOutput&) = delete;
  FrameOutput& operator=(const FrameOutput&) = delete;

  int Start(const Device& device, const Format& format, double rate,
            std::function<void()> on_first,
            std::function<void(int error)> on_error, std::string* doing,
            int32_t* width, int32_t* height) override;
  void Stop() override;
  void End() override;
  void Want(bool wanted) override;

 private:
  /// On the thread of frames, until `stop` tells.
  void Run(std::shared_ptr<Stream> stream, int stop, Layout layout);
  void Deliver(const std::shared_ptr<Stream>& stream, const v4l2_buffer& buffer,
               const Bytes* bytes, int count, const Layout& layout);

  FrameSink sink_;

  // Of the queue of the cameras.
  std::shared_ptr<Stream> stream_;
  std::thread thread_;
  int stop_ = -1;
  bool ended_ = false;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_FRAME_OUTPUT_H_
