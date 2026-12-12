#include "threads.h"

#include <pthread.h>

#include <utility>

namespace zx_camera {

namespace {

struct Posted {
  std::function<void()> task;
  std::shared_ptr<void> state;
  std::mutex* lock;
  const bool* closed;
};

gboolean RunPosted(gpointer data) {
  auto* posted = static_cast<Posted*>(data);
  bool closed;
  {
    std::lock_guard<std::mutex> guard(*posted->lock);
    closed = *posted->closed;
  }
  if (!closed) posted->task();
  return G_SOURCE_REMOVE;
}

void FreePosted(gpointer data) { delete static_cast<Posted*>(data); }

}  // namespace

MainThread::MainThread() : context_(g_main_context_ref_thread_default()) {}

MainThread::~MainThread() {
  Close();
  g_main_context_unref(context_);
}

void MainThread::Post(std::function<void()> task) {
  {
    std::lock_guard<std::mutex> guard(state_->lock);
    if (state_->closed) return;
  }
  // The state stays while a task is on its way, also after this is gone.
  auto* posted =
      new Posted{std::move(task), state_, &state_->lock, &state_->closed};
  // Always through the loop: g_main_context_invoke_full would run it on this
  // thread when the platform thread does not hold the context at the moment.
  GSource* source = g_idle_source_new();
  g_source_set_priority(source, G_PRIORITY_DEFAULT);
  g_source_set_callback(source, RunPosted, posted, FreePosted);
  g_source_attach(source, context_);
  g_source_unref(source);
}

void MainThread::Close() {
  std::lock_guard<std::mutex> guard(state_->lock);
  state_->closed = true;
}

TaskQueue::TaskQueue() {
  thread_ = std::thread([this] { Run(); });
  thread_id_ = thread_.get_id();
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
  if (std::this_thread::get_id() == thread_id_) {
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
  pthread_setname_np(pthread_self(), "zx_camera");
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
}

}  // namespace zx_camera
