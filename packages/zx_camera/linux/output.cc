#include "output.h"

#include <glib.h>

#include <utility>

namespace zx_camera {

namespace {

/// Frames in a row that cannot be read before the log tells.
constexpr int kUnreadableTold = 30;

}  // namespace

FrameSink::FrameSink(const Core* core, zxc_session* session,
                     std::shared_ptr<PreviewTexture> texture, bool mirrored,
                     Output::Listener listener)
    : core_(core),
      session_(session),
      texture_(std::move(texture)),
      mirrored_(mirrored),
      listener_(std::move(listener)) {}

void FrameSink::Arm(std::function<void()> on_first,
                    std::function<void(int error)> on_error,
                    int32_t max_frames) {
  {
    std::lock_guard<std::mutex> guard(lock_);
    on_ = true;
    disposed_ = false;
    on_first_ = std::move(on_first);
    on_error_ = std::move(on_error);
  }
  core_->Start(session_, max_frames);
  core_started_ = true;
  unreadable_ = 0;
}

void FrameSink::Silence() {
  std::lock_guard<std::mutex> guard(lock_);
  on_ = false;
  on_first_ = nullptr;
  on_error_ = nullptr;
}

void FrameSink::Disarm() {
  Silence();
  if (core_started_) {
    core_started_ = false;
    core_->Stop(session_);
  }
}

void FrameSink::End() {
  Disarm();
  if (!ended_) {
    ended_ = true;
    core_->End(session_);
  }
}

void FrameSink::Want(bool wanted) {
  std::lock_guard<std::mutex> guard(lock_);
  wanted_ = wanted;
}

bool FrameSink::ForCore() {
  std::lock_guard<std::mutex> guard(lock_);
  return wanted_ && !disposed_;
}

void FrameSink::Unreadable() {
  // Cameras of USB break a frame of JPEG now and then, the first ones most.
  if (++unreadable_ == kUnreadableTold) {
    g_warning("zx_camera: the camera gives frames that cannot be read.");
  }
}

void FrameSink::Hand(zxc_frame* frame, bool for_core, void (*release)(void*),
                     void* buffer) {
  unreadable_ = 0;
  frame->mirrored = mirrored_ ? 1 : 0;
  if (texture_) texture_->Show(*frame);
  bool gone;
  if (for_core) {
    gone = !core_->Submit(session_, frame, release, buffer);
  } else {
    if (release != nullptr) release(buffer);
    // Nothing for the core, which still tells whether it is gone.
    gone = core_->IsDisposed(session_);
  }
  std::function<void()> first;
  bool told_gone = false;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (on_) first = std::exchange(on_first_, nullptr);
    if (gone && !disposed_) {
      disposed_ = true;
      told_gone = true;
    }
  }
  if (first) first();
  if (told_gone) listener_.on_disposed();
}

void FrameSink::Fail(int error) {
  std::function<void(int error)> on_error;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (!on_) return;
    on_ = false;
    on_error = std::exchange(on_error_, nullptr);
  }
  if (on_error) on_error(error);
}

}  // namespace zx_camera
