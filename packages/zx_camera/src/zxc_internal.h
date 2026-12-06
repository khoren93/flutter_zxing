/* What the files of the core share. */
#ifndef ZXC_INTERNAL_H
#define ZXC_INTERNAL_H

#include "zxc.h"
#include "zxc_os.h"

/* Whether images are made with the vector instructions of the processor, where
 * there are such code paths: NEON on arm64. They give the same bytes; tests turn
 * it off to compare. */
extern bool zxc_image_simd;

/* Memory that callers free with zxc_free. NULL if there is none. */
void* zxc_alloc(size_t size);

/* Frees the large blocks zxc_free keeps for zxc_alloc. */
void zxc_pool_trim(void);

/* Times of the last second, for averages. */
enum { ZXC_WINDOW = 64 };

typedef struct zxc_sample {
  int64_t time;
  int64_t processing;
  int64_t latency;
} zxc_sample;

typedef struct zxc_window {
  zxc_sample samples[ZXC_WINDOW];
  uint32_t count;
} zxc_window;

void zxc_window_add(zxc_window* window, zxc_sample sample);

/* The number of samples of the last second; the newest is 0. */
int32_t zxc_window_size(const zxc_window* window, int64_t now);
const zxc_sample* zxc_window_at(const zxc_window* window, int32_t index);

/* A frame that tasks hold, in a slot of its session. */
typedef struct zxc_held {
  zxc_frame frame; /* First: tasks get a pointer to it. */
  zxc_session* session;
  void (*release)(void* buffer);
  void* buffer;
  int32_t users;   /* Tasks that wait for it or work on it; 0: free. */
  int32_t leaving; /* Of these, those about to wait for another. */
} zxc_held;

struct zxc_session {
  zxc_camera* camera;
  zxc_count refs; /* The platform and the frames held. */
  int32_t max_frames;
  int32_t held_count;
  zxc_held held[ZXC_MAX_FRAMES];
};

struct zxc_camera {
  zxc_post post;
  zxc_count refs; /* Dart, the sessions and the tasks. */
  zxc_mutex lock; /* Of all that follows, and of the sessions and tasks. */
  bool disposed;
  zxc_session* session; /* The one frames come from. */
  zxc_task* tasks;      /* Those that run. */
  uint64_t sequence;    /* Of the next frame. */
  uint64_t lost;
  int32_t held_count;
  int64_t last_time; /* Of the last frame, 0 if there was none. */
  int64_t gap;       /* From the one before to it. */
  zxc_window arrivals;
};

void zxc_camera_unref(zxc_camera* camera);

/* Whether the planes are those of the format, and as large as the frame. */
bool zxc_frame_is_sound(const zxc_frame* frame);

/* Buffers to give back to the platform when the lock is not held any more. */
typedef struct zxc_returns {
  int32_t count;
  struct {
    void (*release)(void* buffer);
    void* buffer;
    zxc_session* session;
  } items[ZXC_MAX_FRAMES];
} zxc_returns;

/* One user less. Under the lock. */
void zxc_held_drop(zxc_held* held, zxc_returns* returns);

/* Not under the lock. */
void zxc_return_all(zxc_returns* returns);

typedef struct zxc_message zxc_message;
typedef struct zxc_result_node zxc_result_node;

struct zxc_task {
  zxc_camera* camera;
  zxc_count refs; /* Dart, and the thread or the isolate that processes. */
  zxc_task* next; /* In zxc_camera.tasks. */
  int64_t port;

  /* What it does. */
  bool running;  /* Has a thread or an isolate. */
  bool stopping; /* Cancelled. */
  bool ended;
  bool enabled;
  bool accepts;       /* In zxc_session_submit: gets the frame. */
  int64_t interval;   /* Between frames; 0: any. */
  int64_t due;        /* When the next one is. */
  uint64_t since;     /* The first frame whose results count. */
  zxc_held* waiting;  /* The frame to process next. */
  zxc_held* working;  /* The frame in work. */
  int64_t work_start; /* Of the frame in work, or the last. */

  /* A native processor, on a thread. */
  zxc_processor* processor;
  bool assigned;          /* Has been given what to do, or an isolate. */
  zxc_task* next_claimed; /* Among the tasks of all cameras. */
  zxc_cond wake;
  zxc_message* first_message;
  zxc_message* last_message;
  bool one_at_a_time; /* Waits until the owner comes for the next result. */

  /* An isolate. */
  bool expected; /* It is to detach, and has not. */
  int64_t worker_port;
  bool worker_woken; /* It is going to look for a frame. */

  /* Results. */
  bool owner_woken; /* The isolate of the app is going to look for them. */
  zxc_result_node* first_result;
  zxc_result_node* last_result;
  uint64_t next_group; /* One per call of the processor. */
  int32_t group_count; /* Groups in the line. */

  uint64_t processed;
  uint64_t skipped;
  uint64_t failed;
  uint64_t results_lost;
  zxc_window work;
};

/* Under the lock: */

/* Whether the task gets a frame captured at `time`. */
bool zxc_task_accepts(const zxc_task* task, int64_t time);

/* Drops the waiting frame. */
void zxc_task_drop_waiting(zxc_task* task, zxc_returns* returns);

/* Gives it the frame to wait for, when none does. */
void zxc_task_offer(zxc_task* task, zxc_held* held);

/* Ends it as soon as it has finished what it does. */
void zxc_task_stop(zxc_task* task, zxc_returns* returns);

/* Results, by the context of a processor: */

/* Takes over `info->data`. */
void zxc_context_emit_owned(zxc_context* context, const zxc_result* info);

/* A processor that makes images; NULL if out of memory. */
zxc_processor* zxc_images_create(const zxc_image_options* options);

#endif /* ZXC_INTERNAL_H */
