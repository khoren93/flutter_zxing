#ifndef ZX_CAMERA_PIPEWIRE_API_H_
#define ZX_CAMERA_PIPEWIRE_API_H_

#include <pipewire/pipewire.h>

namespace zx_camera {

// The functions of libpipewire that the plugin calls, which it loads when it
// runs: an app works without PipeWire, only its cameras are not there then.
// The rest of what the headers have is inline.
#define ZX_CAMERA_PIPEWIRE_FUNCTIONS(X) \
  X(pw_init)                            \
  X(pw_thread_loop_new)                 \
  X(pw_thread_loop_destroy)             \
  X(pw_thread_loop_start)               \
  X(pw_thread_loop_stop)                \
  X(pw_thread_loop_lock)                \
  X(pw_thread_loop_unlock)              \
  X(pw_thread_loop_signal)              \
  X(pw_thread_loop_timed_wait_full)     \
  X(pw_thread_loop_get_time)            \
  X(pw_thread_loop_get_loop)            \
  X(pw_context_new)                     \
  X(pw_context_destroy)                 \
  X(pw_context_connect)                 \
  X(pw_context_connect_fd)              \
  X(pw_core_disconnect)                 \
  X(pw_proxy_add_listener)              \
  X(pw_proxy_destroy)                   \
  X(pw_proxy_sync)                      \
  X(pw_properties_new)                  \
  X(pw_stream_new)                      \
  X(pw_stream_destroy)                  \
  X(pw_stream_add_listener)             \
  X(pw_stream_connect)                  \
  X(pw_stream_disconnect)               \
  X(pw_stream_dequeue_buffer)           \
  X(pw_stream_queue_buffer)             \
  X(pw_stream_update_params)

struct PipeWireApi {
#define ZX_CAMERA_DECLARE(name) decltype(&::name) name;
  ZX_CAMERA_PIPEWIRE_FUNCTIONS(ZX_CAMERA_DECLARE)
#undef ZX_CAMERA_DECLARE

  /// Loaded and initialized once; null if there is no libpipewire, or it
  /// lacks a function.
  static const PipeWireApi* Get();
};

/// Holds the lock of a thread loop for a scope.
class LoopLock {
 public:
  LoopLock(const PipeWireApi* api, pw_thread_loop* loop)
      : api_(api), loop_(loop) {
    api_->pw_thread_loop_lock(loop_);
  }
  ~LoopLock() { api_->pw_thread_loop_unlock(loop_); }

  LoopLock(const LoopLock&) = delete;
  LoopLock& operator=(const LoopLock&) = delete;

 private:
  const PipeWireApi* const api_;
  pw_thread_loop* const loop_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_PIPEWIRE_API_H_
