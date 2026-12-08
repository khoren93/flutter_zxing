#ifndef ZX_CAMERA_PIPEWIRE_OUTPUT_H_
#define ZX_CAMERA_PIPEWIRE_OUTPUT_H_

#include <memory>
#include <string>

#include "output.h"
#include "pipewire_connection.h"
#include "pixels.h"

namespace zx_camera {

/// The output of a camera of PipeWire: a stream from its node. Its frames are
/// copied, which gives the buffer back to PipeWire at once; those the core
/// does not read as they are become NV12, RGBA or I420 in the copy.
class PipeWireOutput : public Output {
 public:
  PipeWireOutput(std::shared_ptr<PipeWireConnection> pipewire, const Core* core,
                 zxc_session* session, std::shared_ptr<PreviewTexture> texture,
                 bool mirrored, Listener listener);
  ~PipeWireOutput() override;

  PipeWireOutput(const PipeWireOutput&) = delete;
  PipeWireOutput& operator=(const PipeWireOutput&) = delete;

  int Start(const Device& device, const Format& format, double rate,
            std::function<void()> on_first,
            std::function<void(int error)> on_error, std::string* doing,
            int32_t* width, int32_t* height) override;
  void Stop() override;
  void End() override;
  void Want(bool wanted) override;

 private:
  // On PipeWire's thread.
  static void OnStateChanged(void* data, pw_stream_state old,
                             pw_stream_state state, const char* error);
  static void OnParamChanged(void* data, uint32_t id, const spa_pod* param);
  static void OnProcess(void* data);
  void Deliver(const spa_buffer& buffer);

  const std::shared_ptr<PipeWireConnection> pipewire_;
  FrameSink sink_;
  bool ended_ = false;

  // Under the lock of the loop.
  pw_stream* stream_ = nullptr;
  spa_hook stream_listener_ = {};
  Layout layout_;
  bool has_layout_ = false;
  bool was_on_ = false;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_PIPEWIRE_OUTPUT_H_
