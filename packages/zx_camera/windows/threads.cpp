#include "threads.h"

#include <objbase.h>

namespace zx_camera {

namespace {

constexpr wchar_t kWindowClass[] = L"ZxCameraMainThread";
constexpr UINT kRun = WM_APP + 1;

}  // namespace

MainThread::MainThread() {
  static const ATOM window_class = [] {
    WNDCLASSW description = {};
    description.lpfnWndProc = Procedure;
    description.hInstance = GetModuleHandleW(nullptr);
    description.lpszClassName = kWindowClass;
    return RegisterClassW(&description);
  }();
  if (window_class == 0) return;
  // A window for messages only, never shown.
  window_ = CreateWindowExW(0, kWindowClass, L"", 0, 0, 0, 0, 0, HWND_MESSAGE,
                            nullptr, GetModuleHandleW(nullptr), nullptr);
  if (window_ != nullptr) {
    SetWindowLongPtrW(window_, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(this));
  }
}

MainThread::~MainThread() { Close(); }

void MainThread::Post(std::function<void()> task) {
  std::lock_guard<std::mutex> guard(lock_);
  if (closed_ || window_ == nullptr) return;
  const bool tell = tasks_.empty();
  tasks_.push_back(std::move(task));
  if (tell) PostMessageW(window_, kRun, 0, 0);
}

void MainThread::Close() {
  std::deque<std::function<void()>> dropped;
  HWND window;
  {
    std::lock_guard<std::mutex> guard(lock_);
    closed_ = true;
    dropped.swap(tasks_);
    window = window_;
    window_ = nullptr;
  }
  if (window != nullptr) DestroyWindow(window);
}

void MainThread::RunAll() {
  std::deque<std::function<void()>> tasks;
  {
    std::lock_guard<std::mutex> guard(lock_);
    tasks.swap(tasks_);
  }
  for (auto& task : tasks) {
    {
      std::lock_guard<std::mutex> guard(lock_);
      if (closed_) return;
    }
    task();
  }
}

LRESULT CALLBACK MainThread::Procedure(HWND window, UINT message, WPARAM wparam,
                                       LPARAM lparam) {
  if (message == kRun) {
    auto* self =
        reinterpret_cast<MainThread*>(GetWindowLongPtrW(window, GWLP_USERDATA));
    if (self != nullptr) self->RunAll();
    return 0;
  }
  return DefWindowProcW(window, message, wparam, lparam);
}

TaskQueue::TaskQueue() {
  thread_ = std::thread([this] { Run(); });
}

TaskQueue::~TaskQueue() { Stop(); }

void TaskQueue::Post(std::function<void()> task) {
  PostAfter(std::chrono::milliseconds(0), std::move(task));
}

void TaskQueue::PostAfter(std::chrono::milliseconds delay,
                          std::function<void()> task) {
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (stopping_) return;
    // Of those due at the same time, the one posted first runs first.
    tasks_.emplace(Clock::now() + delay, std::move(task));
  }
  wake_.notify_one();
}

void TaskQueue::Sync(std::function<void()> task) {
  if (GetCurrentThreadId() == thread_id_) {
    task();
    return;
  }
  std::mutex lock;
  std::condition_variable done;
  bool finished = false;
  {
    std::lock_guard<std::mutex> guard(lock_);
    if (stopping_) return;
    tasks_.emplace(Clock::now(), [&] {
      task();
      std::lock_guard<std::mutex> finish(lock);
      finished = true;
      done.notify_one();
    });
  }
  wake_.notify_one();
  std::unique_lock<std::mutex> wait(lock);
  done.wait(wait, [&] { return finished; });
}

void TaskQueue::Stop() {
  {
    std::lock_guard<std::mutex> guard(lock_);
    stopping_ = true;
  }
  wake_.notify_one();
  if (thread_.joinable()) thread_.join();
  tasks_.clear();
}

void TaskQueue::Run() {
  thread_id_ = GetCurrentThreadId();
  SetThreadDescription(GetCurrentThread(), L"zx_camera cameras");
  const HRESULT com = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  std::unique_lock<std::mutex> guard(lock_);
  while (!stopping_) {
    if (tasks_.empty()) {
      wake_.wait(guard);
      continue;
    }
    const auto first = tasks_.begin();
    if (first->first > Clock::now()) {
      wake_.wait_until(guard, first->first);
      continue;
    }
    std::function<void()> task = std::move(first->second);
    tasks_.erase(first);
    guard.unlock();
    task();
    task = nullptr;
    guard.lock();
  }
  guard.unlock();
  if (SUCCEEDED(com)) CoUninitialize();
}

}  // namespace zx_camera
