/* Tasks: processors on threads, isolates that take frames, and results. */
#include <stdlib.h>

#include "zxc_internal.h"

enum { MAX_RESULT_GROUPS = 8 };

struct zxc_message {
  zxc_message* next;
  size_t size; /* Of the data, which follows. */
};

struct zxc_result_node {
  zxc_result_node* next;
  uint64_t group;
  int32_t kind;    /* ZXC_TOOK_RESULT or ZXC_TOOK_ERROR. */
  bool of_message; /* Not of a frame. */
  zxc_result result;
};

/* What a processor gets as a context. */
typedef struct task_context {
  zxc_context base; /* First. */
  zxc_task* task;
  const zxc_frame* frame; /* NULL for a message. */
  uint64_t group;
  bool failed;
} task_context;

/* An empty message. */
static void post(const zxc_task* task, int64_t port) {
  /* A Dart_CObject of dart_native_api.h: its type, 0 for null, and the room of
   * its largest value. */
  struct {
    int32_t type;
    int64_t value[5];
  } message = {0};
  task->camera->post(port, &message);
}

static void wake_owner(zxc_task* task) {
  if (task->owner_woken) return;
  task->owner_woken = true;
  post(task, task->port);
}

/* Frames. */

bool zxc_task_accepts(const zxc_task* task, int64_t time) {
  if (!task->enabled || task->stopping) return false;
  /* The frame nearest to when one is due: the next one would be a gap later. */
  return task->interval == 0 || task->due - time <= task->camera->gap / 2;
}

void zxc_task_drop_waiting(zxc_task* task, zxc_returns* returns) {
  if (task->waiting == NULL) return;
  zxc_held_drop(task->waiting, returns);
  task->waiting = NULL;
}

void zxc_task_offer(zxc_task* task, zxc_held* held) {
  const int64_t time = held->frame.time_ns;
  /* Too late to make up for, or the next one would come in a burst. */
  const bool missed = time - task->due > task->interval / 2;
  task->due = (missed ? time : task->due) + task->interval;
  task->waiting = held;
  held->users++;
  if (task->processor != NULL) {
    zxc_cond_signal(&task->wake);
  } else if (task->working == NULL && !task->worker_woken) {
    task->worker_woken = true;
    post(task, task->worker_port);
  }
}

static const zxc_frame* begin_work(zxc_task* task) {
  task->working = task->waiting;
  task->waiting = NULL;
  task->work_start = zxc_now();
  return &task->working->frame;
}

static void finish_work(zxc_task* task, bool failed, zxc_returns* returns) {
  const int64_t now = zxc_now();
  task->processed++;
  if (failed) task->failed++;
  zxc_window_add(&task->work, (zxc_sample){now, now - task->work_start,
                                           now - task->working->frame.time_ns});
  zxc_held_drop(task->working, returns);
  task->working = NULL;
}

/* Results. */

static void free_result(zxc_result_node* node) {
  zxc_free(node->result.data);
  free(node);
}

/* Takes the first result out of the line. */
static zxc_result_node* pop_result(zxc_task* task) {
  zxc_result_node* node = task->first_result;
  task->first_result = node->next;
  if (node->next == NULL) task->last_result = NULL;
  if (node->next == NULL || node->next->group != node->group) {
    task->group_count--;
  }
  return node;
}

static void append_result(zxc_task* task, zxc_result_node* node) {
  node->next = NULL;
  if (task->last_result == NULL || task->last_result->group != node->group) {
    task->group_count++;
  }
  if (task->last_result == NULL) {
    task->first_result = node;
  } else {
    task->last_result->next = node;
  }
  task->last_result = node;
}

/* Drops the results of frames. */
static void drop_results(zxc_task* task) {
  zxc_result_node* node = task->first_result;
  task->first_result = NULL;
  task->last_result = NULL;
  task->group_count = 0;
  while (node != NULL) {
    zxc_result_node* next = node->next;
    if (node->of_message) {
      append_result(task, node);
    } else {
      free_result(node);
    }
    node = next;
  }
}

/* Takes over info->data. */
static void add_result(task_context* context, int32_t kind,
                       const zxc_result* info) {
  zxc_task* task = context->task;
  zxc_result_node* node = malloc(sizeof *node);
  if (node != NULL) {
    node->group = context->group;
    node->kind = kind;
    node->of_message = context->frame == NULL;
    node->result = *info;
  }
  zxc_mutex_lock(&task->camera->lock);
  if (context->frame != NULL && context->frame->sequence < task->since) {
    /* Turned off meanwhile: not lost, not wanted. */
    zxc_mutex_unlock(&task->camera->lock);
    if (node != NULL) {
      free_result(node);
    } else {
      zxc_free(info->data);
    }
    return;
  }
  if (node != NULL) {
    append_result(task, node);
    while (task->group_count > MAX_RESULT_GROUPS) {
      free_result(pop_result(task));
      task->results_lost++;
    }
    wake_owner(task);
  } else {
    task->results_lost++;
  }
  zxc_mutex_unlock(&task->camera->lock);
  if (node == NULL) zxc_free(info->data);
}

static void describe(const zxc_frame* frame, zxc_result* result) {
  result->time_ns = frame->time_ns;
  result->sequence = frame->sequence;
  result->frame_width = frame->width;
  result->frame_height = frame->height;
  result->rotation = frame->rotation;
  result->mirrored = frame->mirrored;
  result->crop_width = frame->width;
  result->crop_height = frame->height;
}

/* A copy of the data, as a result. */
static void add_copy(task_context* context, int32_t kind, const void* data,
                     size_t size) {
  zxc_result result = {0};
  if (data == NULL) size = 0;
  if (size > 0) {
    result.data = zxc_alloc(size);
    if (result.data == NULL) {
      zxc_mutex_lock(&context->task->camera->lock);
      context->task->results_lost++;
      zxc_mutex_unlock(&context->task->camera->lock);
      return;
    }
    memcpy(result.data, data, size);
    result.size = (int64_t)size;
  }
  if (context->frame != NULL) describe(context->frame, &result);
  add_result(context, kind, &result);
}

static void context_emit(zxc_context* base, const void* data, size_t size) {
  task_context* context = (task_context*)base;
  if (context->frame == NULL) return;
  add_copy(context, ZXC_TOOK_RESULT, data, size);
}

static void context_fail(zxc_context* base, const char* message) {
  task_context* context = (task_context*)base;
  context->failed = true;
  add_copy(context, ZXC_TOOK_ERROR, message,
           message == NULL ? 0 : strlen(message));
}

void zxc_context_emit_owned(zxc_context* context, const zxc_result* info) {
  add_result((task_context*)context, ZXC_TOOK_RESULT, info);
}

static task_context make_context(zxc_task* task, const zxc_frame* frame) {
  task_context context = {0};
  context.base.struct_size = (uint32_t)sizeof context.base;
  context.base.emit = context_emit;
  context.base.fail = context_fail;
  context.task = task;
  context.frame = frame;
  context.group = task->next_group++;
  return context;
}

int32_t zxc_task_take_result(zxc_task* task, zxc_result* out) {
  zxc_result_node* node = NULL;
  int32_t took = ZXC_TOOK_NOTHING;
  zxc_mutex_lock(&task->camera->lock);
  if (task->first_result != NULL) {
    node = pop_result(task);
    took = node->kind;
  } else if (task->ended) {
    took = ZXC_TOOK_END;
  } else {
    task->owner_woken = false;
    /* It has come for the next one. */
    if (task->one_at_a_time) zxc_cond_signal(&task->wake);
  }
  zxc_mutex_unlock(&task->camera->lock);
  if (node != NULL) {
    *out = node->result;
    free(node);
  }
  return took;
}

/* The life of a task. */

zxc_task* zxc_task_create(zxc_camera* camera, int64_t port) {
  zxc_task* task = calloc(1, sizeof *task);
  if (task == NULL) return NULL;
  task->camera = camera;
  task->refs = 1;
  task->port = port;
  task->enabled = true;
  zxc_cond_init(&task->wake);
  zxc_count_up(&camera->refs);
  return task;
}

static void task_unref(zxc_task* task) {
  zxc_camera* camera = task->camera;
  if (!zxc_count_down(&task->refs)) return;
  while (task->first_result != NULL) free_result(pop_result(task));
  zxc_cond_destroy(&task->wake);
  free(task);
  zxc_camera_unref(camera);
}

/* Adds the task to those that get frames, on behalf of a thread or an isolate,
 * which holds a reference. */
static bool start(zxc_task* task, int64_t worker_port) {
  zxc_camera* camera = task->camera;
  bool started = false;
  zxc_mutex_lock(&camera->lock);
  if (!task->stopping && !task->running && !camera->disposed) {
    task->running = true;
    task->worker_port = worker_port;
    task->next = camera->tasks;
    camera->tasks = task;
    started = true;
  }
  zxc_mutex_unlock(&camera->lock);
  return started;
}

/* Under the lock. */
static void leave_camera(zxc_task* task) {
  zxc_task** link = &task->camera->tasks;
  while (*link != task) link = &(*link)->next;
  *link = task->next;
  task->ended = true;
}

void zxc_task_stop(zxc_task* task, zxc_returns* returns) {
  if (task->stopping) return;
  task->stopping = true;
  zxc_task_drop_waiting(task, returns);
  if (!task->running) task->ended = true;
  zxc_cond_signal(&task->wake);
}

static void detach(zxc_task* task) {
  zxc_returns returns = {0};
  zxc_mutex_lock(&task->camera->lock);
  zxc_task_stop(task, &returns);
  if (task->working != NULL) {
    zxc_held_drop(task->working, &returns);
    task->working = NULL;
  }
  if (!task->ended) leave_camera(task);
  zxc_mutex_unlock(&task->camera->lock);
  zxc_return_all(&returns);
  task_unref(task);
}

void zxc_task_cancel(zxc_task* task) {
  zxc_returns returns = {0};
  zxc_mutex_lock(&task->camera->lock);
  zxc_task_stop(task, &returns);
  zxc_mutex_unlock(&task->camera->lock);
  zxc_return_all(&returns);
}

void zxc_task_release(zxc_task* task) {
  zxc_task_cancel(task);
  task_unref(task);
}

uint64_t zxc_task_set_enabled(zxc_task* task, bool enabled) {
  zxc_returns returns = {0};
  uint64_t since;
  zxc_mutex_lock(&task->camera->lock);
  if (task->enabled && !enabled) {
    task->since = task->camera->sequence;
    zxc_task_drop_waiting(task, &returns);
    drop_results(task);
  }
  task->enabled = enabled;
  since = task->since;
  zxc_mutex_unlock(&task->camera->lock);
  zxc_return_all(&returns);
  return since;
}

void zxc_task_set_max_rate(zxc_task* task, double rate) {
  const double nanoseconds = rate > 0 ? 1e9 / rate : 0;
  const int64_t interval =
      nanoseconds < 1e15 ? (int64_t)nanoseconds : (int64_t)1e15;
  zxc_mutex_lock(&task->camera->lock);
  if (task->due != 0) task->due += interval - task->interval;
  task->interval = interval;
  zxc_mutex_unlock(&task->camera->lock);
}

void zxc_task_get_stats(zxc_task* task, zxc_task_stats* out) {
  const int64_t now = zxc_now();
  int64_t processing = 0;
  int64_t latency = 0;
  int32_t count, i;
  zxc_mutex_lock(&task->camera->lock);
  out->processed = task->processed;
  out->skipped = task->skipped;
  out->failed = task->failed;
  out->results_lost = task->results_lost;
  count = zxc_window_size(&task->work, now);
  for (i = 0; i < count; i++) {
    processing += zxc_window_at(&task->work, i)->processing;
    latency += zxc_window_at(&task->work, i)->latency;
  }
  zxc_mutex_unlock(&task->camera->lock);
  out->processing_ns = count == 0 ? 0 : processing / count;
  out->latency_ns = count == 0 ? 0 : latency / count;
}

/* Processors. */

static zxc_mutex claim_lock = ZXC_MUTEX_INIT;
static zxc_task* claims;

/* Makes the processor that of the task, unless it is that of another or the
 * task has been given something to do before. */
static bool claim(zxc_task* task, zxc_processor* processor) {
  zxc_task* other;
  bool claimed = false;
  zxc_mutex_lock(&claim_lock);
  for (other = claims; other != NULL; other = other->next_claimed) {
    if (other->processor == processor) break;
  }
  if (other == NULL && !task->assigned) {
    task->assigned = true;
    task->processor = processor;
    task->next_claimed = claims;
    claims = task;
    claimed = true;
  }
  zxc_mutex_unlock(&claim_lock);
  return claimed;
}

/* Destroys the processor of the task. From then on, another one may have its
 * address. */
static void destroy_processor(zxc_task* task) {
  zxc_processor* processor = task->processor;
  zxc_task** link = &claims;
  zxc_mutex_lock(&claim_lock);
  while (*link != task) link = &(*link)->next_claimed;
  *link = task->next_claimed;
  task->processor = NULL;
  zxc_mutex_unlock(&claim_lock);
  if (processor->destroy != NULL) processor->destroy(processor);
}

static zxc_message* pop_message(zxc_task* task) {
  zxc_message* message = task->first_message;
  task->first_message = message->next;
  if (message->next == NULL) task->last_message = NULL;
  return message;
}

/* Under the lock, like the two below, which let go of it for the processor. */
static bool can_process(const zxc_task* task) {
  /* One at a time: not before the owner has taken what there was and has come
   * for more, so that it gets the frame that is the last one then. */
  return task->waiting != NULL &&
         !(task->one_at_a_time && task->owner_woken);
}

static void deliver_message(zxc_task* task) {
  zxc_processor* processor = task->processor;
  zxc_message* message = pop_message(task);
  task_context context = make_context(task, NULL);
  zxc_mutex_unlock(&task->camera->lock);
  processor->message(processor, message + 1, message->size, &context.base);
  free(message);
  zxc_mutex_lock(&task->camera->lock);
}

static void process_frame(zxc_task* task) {
  zxc_processor* processor = task->processor;
  const zxc_frame* frame = begin_work(task);
  task_context context = make_context(task, frame);
  zxc_returns returns = {0};
  zxc_mutex_unlock(&task->camera->lock);
  processor->process(processor, frame, &context.base);
  zxc_mutex_lock(&task->camera->lock);
  finish_work(task, context.failed, &returns);
  zxc_mutex_unlock(&task->camera->lock);
  zxc_return_all(&returns);
  zxc_mutex_lock(&task->camera->lock);
}

static void run(void* argument) {
  zxc_task* task = argument;
  zxc_mutex* lock = &task->camera->lock;
  zxc_mutex_lock(lock);
  for (;;) {
    if (task->first_message != NULL) {
      deliver_message(task);
    } else if (task->stopping) {
      break;
    } else if (can_process(task)) {
      process_frame(task);
    } else {
      zxc_cond_wait(&task->wake, lock);
    }
  }
  zxc_mutex_unlock(lock);
  destroy_processor(task);
  zxc_mutex_lock(lock);
  leave_camera(task);
  wake_owner(task);
  zxc_mutex_unlock(lock);
  task_unref(task);
}

static int32_t check(const zxc_processor* processor) {
  /* What the first header had: stays so when the struct grows. */
  const size_t size =
      offsetof(zxc_processor, message) + sizeof processor->message;
  if (processor->abi_version != ZXC_ABI_VERSION) return ZXC_ERROR_ABI;
  if (processor->struct_size < size || processor->destroy == NULL ||
      processor->process == NULL) {
    return ZXC_ERROR_INVALID;
  }
  return ZXC_OK;
}

static int32_t run_processor(zxc_task* task, zxc_processor* processor,
                             bool one_at_a_time) {
  int32_t error;
  if (processor == NULL) return ZXC_ERROR_NULL;
  if (!claim(task, processor)) return ZXC_ERROR_IN_USE;
  task->one_at_a_time = one_at_a_time;
  error = check(processor);
  if (error == ZXC_OK && !start(task, 0)) error = ZXC_ERROR_ENDED;
  if (error == ZXC_OK) {
    zxc_count_up(&task->refs);
    if (!zxc_thread_start(run, task)) {
      detach(task);
      error = ZXC_ERROR_SYSTEM;
    }
  }
  if (error != ZXC_OK) destroy_processor(task);
  return error;
}

int32_t zxc_task_run(zxc_task* task, zxc_processor* processor) {
  return run_processor(task, processor, false);
}

int32_t zxc_task_run_images(zxc_task* task, const zxc_image_options* options) {
  zxc_processor* processor = zxc_images_create(options);
  int32_t error;
  if (processor == NULL) return ZXC_ERROR_SYSTEM;
  error = run_processor(task, processor, true);
  if (error == ZXC_ERROR_IN_USE) processor->destroy(processor);
  return error;
}

bool zxc_task_send(zxc_task* task, const void* data, size_t size) {
  zxc_message* message = malloc(sizeof *message + size);
  bool sent = false;
  if (message == NULL) return false;
  message->next = NULL;
  message->size = size;
  if (size > 0) memcpy(message + 1, data, size);
  zxc_mutex_lock(&task->camera->lock);
  /* The processor lives as long as the task is not stopping. */
  if (!task->stopping && task->processor != NULL &&
      task->processor->message != NULL) {
    if (task->last_message == NULL) {
      task->first_message = message;
    } else {
      task->last_message->next = message;
    }
    task->last_message = message;
    zxc_cond_signal(&task->wake);
    sent = true;
  }
  zxc_mutex_unlock(&task->camera->lock);
  if (!sent) free(message);
  return sent;
}

/* Isolates. */

void zxc_task_expect_isolate(zxc_task* task) {
  bool expected;
  zxc_mutex_lock(&claim_lock);
  task->assigned = true;
  zxc_mutex_unlock(&claim_lock);
  zxc_mutex_lock(&task->camera->lock);
  expected = task->expected;
  task->expected = true;
  zxc_mutex_unlock(&task->camera->lock);
  if (!expected) zxc_count_up(&task->refs);
}

bool zxc_task_attach(zxc_task* task, int64_t port) { return start(task, port); }

const zxc_frame* zxc_task_take_frame(zxc_task* task) {
  const zxc_frame* frame = NULL;
  zxc_mutex_lock(&task->camera->lock);
  task->worker_woken = false;
  if (task->waiting != NULL && task->working == NULL) frame = begin_work(task);
  zxc_mutex_unlock(&task->camera->lock);
  return frame;
}

void zxc_task_add_lost(zxc_task* task) {
  zxc_mutex_lock(&task->camera->lock);
  task->results_lost++;
  zxc_mutex_unlock(&task->camera->lock);
}

bool zxc_task_finish_frame(zxc_task* task, bool failed) {
  zxc_returns returns = {0};
  bool more;
  zxc_mutex_lock(&task->camera->lock);
  if (task->working != NULL) finish_work(task, failed, &returns);
  more = task->waiting != NULL;
  if (more) task->worker_woken = true;
  zxc_mutex_unlock(&task->camera->lock);
  zxc_return_all(&returns);
  return more;
}

void zxc_task_detach(zxc_task* task) {
  bool expected;
  zxc_mutex_lock(&task->camera->lock);
  expected = task->expected;
  task->expected = false;
  zxc_mutex_unlock(&task->camera->lock);
  if (expected) detach(task);
}
