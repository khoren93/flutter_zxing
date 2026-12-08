#ifndef ZX_CAMERA_THREADS_H_
#define ZX_CAMERA_THREADS_H_

#include <glib.h>

#include <chrono>
#include <condition_variable>
#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <thread>

namespace zx_camera {

/// Runs functions on the platform thread: that of GTK, of the windows and of
/// the messages to Dart.
class MainThread {
 public:
  /// On the platform thread.
  MainThread();
  ~MainThread();

  MainThread(const MainThread&) = delete;
  MainThread& operator=(const MainThread&) = delete;

  /// From any thread. Nothing runs after `Close`.
  void Post(std::function<void()> task);

  /// On the platform thread: drops what has not run.
  void Close();

 private:
  struct State {
    std::mutex lock;
    bool closed = false;
  };

  GMainContext* const context_;
  const std::shared_ptr<State> state_ = std::make_shared<State>();
};

/// A thread of its own that runs functions one after another, and after a
/// time: that of the cameras, which take their time to turn on and off.
class TaskQueue {
 public:
  TaskQueue();
  ~TaskQueue();

  TaskQueue(const TaskQueue&) = delete;
  TaskQueue& operator=(const TaskQueue&) = delete;

  void Post(std::function<void()> task);
  void PostAfter(std::chrono::milliseconds delay, std::function<void()> task);

  /// Runs `task` and waits for it.
  void Sync(std::function<void()> task);

  /// Finishes the task in work, drops the others, and ends the thread.
  void Stop();

 private:
  using Clock = std::chrono::steady_clock;

  void Run();

  std::mutex lock_;
  std::condition_variable wake_;
  std::multimap<Clock::time_point, std::function<void()>> tasks_;
  bool stopping_ = false;
  std::thread thread_;
  std::thread::id thread_id_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_THREADS_H_
