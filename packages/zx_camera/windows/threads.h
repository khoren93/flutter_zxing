#ifndef ZX_CAMERA_THREADS_H_
#define ZX_CAMERA_THREADS_H_

#include <windows.h>

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <deque>
#include <functional>
#include <map>
#include <mutex>
#include <thread>
#include <utility>

namespace zx_camera {

/// Runs functions on the platform thread: that of the windows and of the
/// messages to Dart.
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
  static LRESULT CALLBACK Procedure(HWND window, UINT message, WPARAM wparam,
                                    LPARAM lparam);
  void RunAll();

  HWND window_ = nullptr;
  std::mutex lock_;
  std::deque<std::function<void()>> tasks_;
  bool closed_ = false;
};

/// A thread of its own that runs functions one after another, and after a
/// time: that of the cameras, which take their time to turn on and off. COM
/// is the multithreaded one there.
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
  std::atomic<DWORD> thread_id_{0};
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_THREADS_H_
