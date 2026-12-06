/* Cameras and sessions: frames on their way from a platform to the tasks. */
#include <stdlib.h>

#include "zxc_internal.h"

static const int64_t second = 1000000000;

/*
 * Memory of results. The system clears the pages of a new large block when it
 * is first written, which costs more than filling them: 3.3 ms for the 8 MB of
 * an RGBA image of 1080p on a Pixel 4a, against 0.7 ms for one that was used.
 * So a few large blocks are kept when they are freed, for the next result of
 * the same size: images of a camera come one after another. Only while there is
 * a camera: the last one to go frees them.
 */
enum {
  POOL_SLOTS = 3,
  POOL_SMALLEST = 256 * 1024,
  POOL_LARGEST = 64 * 1024 * 1024,
};

/* Before each block: its size, and the alignment of malloc. The C of MSVC has
 * no max_align_t; its malloc aligns to 16 bytes. */
typedef union header {
  size_t size;
#ifdef _MSC_VER
  char align[16];
#else
  max_align_t align;
#endif
} header;

static zxc_slot pool[POOL_SLOTS];

/* The cameras that have not been freed. */
static zxc_count cameras;

void* zxc_alloc(size_t size) {
  header* h = NULL;
  int i;
  if (size > SIZE_MAX - sizeof *h) return NULL;
  if (size >= POOL_SMALLEST) {
    for (i = 0; i < POOL_SLOTS && h == NULL; i++) {
      h = zxc_slot_take(&pool[i]);
      /* Of this size, or a little larger. */
      if (h != NULL && (h->size < size || h->size - size > size / 4)) {
        if (!zxc_slot_put(&pool[i], h)) free(h);
        h = NULL;
      }
    }
  }
  if (h == NULL) {
    h = malloc(sizeof *h + size);
    if (h == NULL) return NULL;
    h->size = size;
  }
  return h + 1;
}

void zxc_free(void* memory) {
  header* h;
  int i;
  if (memory == NULL) return;
  h = (header*)memory - 1;
  if (h->size >= POOL_SMALLEST && h->size <= POOL_LARGEST) {
    for (i = 0; i < POOL_SLOTS; i++) {
      if (!zxc_slot_put(&pool[i], h)) continue;
      /* The last camera may have gone, now or long ago. */
      if (zxc_count_is_zero(&cameras)) zxc_pool_trim();
      return;
    }
  }
  free(h);
}

void zxc_pool_trim(void) {
  int i;
  for (i = 0; i < POOL_SLOTS; i++) free(zxc_slot_take(&pool[i]));
}

void zxc_window_add(zxc_window* window, zxc_sample sample) {
  window->samples[window->count++ % ZXC_WINDOW] = sample;
}

const zxc_sample* zxc_window_at(const zxc_window* window, int32_t index) {
  return &window->samples[(window->count - 1 - (uint32_t)index) % ZXC_WINDOW];
}

int32_t zxc_window_size(const zxc_window* window, int64_t now) {
  int32_t size = 0;
  while (size < ZXC_WINDOW && (uint32_t)size < window->count &&
         now - zxc_window_at(window, size)->time < second) {
    size++;
  }
  return size;
}

static void session_unref(zxc_session* session) {
  zxc_camera* camera = session->camera;
  if (!zxc_count_down(&session->refs)) return;
  free(session);
  zxc_camera_unref(camera);
}

void zxc_held_drop(zxc_held* held, zxc_returns* returns) {
  if (--held->users > 0) return;
  held->session->held_count--;
  held->session->camera->held_count--;
  returns->items[returns->count].release = held->release;
  returns->items[returns->count].buffer = held->buffer;
  returns->items[returns->count].session = held->session;
  returns->count++;
}

void zxc_return_all(zxc_returns* returns) {
  int32_t i;
  for (i = 0; i < returns->count; i++) {
    returns->items[i].release(returns->items[i].buffer);
    session_unref(returns->items[i].session);
  }
}

zxc_camera* zxc_camera_create(zxc_post post) {
  zxc_camera* camera = calloc(1, sizeof *camera);
  if (camera == NULL) return NULL;
  camera->post = post;
  camera->refs = 1;
  zxc_mutex_init(&camera->lock);
  zxc_count_up(&cameras);
  return camera;
}

void zxc_camera_unref(zxc_camera* camera) {
  if (!zxc_count_down(&camera->refs)) return;
  zxc_mutex_destroy(&camera->lock);
  free(camera);
  zxc_count_down(&cameras);
  /* Its images do not come any more. */
  zxc_pool_trim();
}

/* No frames from the session of the camera any more. */
static void disconnect(zxc_camera* camera, zxc_returns* returns) {
  zxc_task* task;
  camera->session = NULL;
  for (task = camera->tasks; task != NULL; task = task->next) {
    zxc_task_drop_waiting(task, returns);
  }
}

/* The times of frames start over. */
static void restart_clock(zxc_camera* camera) {
  zxc_task* task;
  camera->last_time = 0;
  camera->gap = 0;
  for (task = camera->tasks; task != NULL; task = task->next) task->due = 0;
}

void zxc_camera_dispose(zxc_camera* camera) {
  zxc_returns returns = {0};
  zxc_task* task;
  zxc_task* next;
  zxc_mutex_lock(&camera->lock);
  camera->disposed = true;
  disconnect(camera, &returns);
  for (task = camera->tasks; task != NULL; task = next) {
    next = task->next;
    zxc_task_stop(task, &returns);
  }
  zxc_mutex_unlock(&camera->lock);
  zxc_return_all(&returns);
}

void zxc_camera_release(zxc_camera* camera) {
  zxc_camera_dispose(camera);
  zxc_camera_unref(camera);
}

void zxc_camera_get_stats(zxc_camera* camera, zxc_camera_stats* out) {
  const int64_t now = zxc_now();
  int32_t count;
  zxc_mutex_lock(&camera->lock);
  out->delivered = camera->sequence;
  out->lost = camera->lost;
  out->held = camera->held_count;
  out->reserved = 0;
  out->frame_rate = 0;
  count = zxc_window_size(&camera->arrivals, now);
  if (camera->session != NULL && count > 1) {
    const int64_t span = zxc_window_at(&camera->arrivals, 0)->time -
                         zxc_window_at(&camera->arrivals, count - 1)->time;
    if (span > 0) out->frame_rate = 1e9 * (count - 1) / (double)span;
  }
  zxc_mutex_unlock(&camera->lock);
}

zxc_session* zxc_session_create(zxc_camera* camera) {
  zxc_session* session = calloc(1, sizeof *session);
  if (session == NULL) return NULL;
  session->camera = camera;
  session->refs = 1;
  zxc_count_up(&camera->refs);
  return session;
}

void zxc_session_start(zxc_session* session, int32_t max_frames) {
  zxc_camera* camera = session->camera;
  zxc_returns returns = {0};
  if (max_frames < 1) max_frames = 1;
  if (max_frames > ZXC_MAX_FRAMES) max_frames = ZXC_MAX_FRAMES;
  zxc_mutex_lock(&camera->lock);
  if (camera->session != session) {
    disconnect(camera, &returns);
    restart_clock(camera);
    camera->arrivals.count = 0;
  }
  if (!camera->disposed) camera->session = session;
  session->max_frames = max_frames;
  zxc_mutex_unlock(&camera->lock);
  zxc_return_all(&returns);
}

void zxc_session_stop(zxc_session* session) {
  zxc_camera* camera = session->camera;
  zxc_returns returns = {0};
  zxc_mutex_lock(&camera->lock);
  if (camera->session == session) disconnect(camera, &returns);
  zxc_mutex_unlock(&camera->lock);
  zxc_return_all(&returns);
}

void zxc_session_end(zxc_session* session) {
  zxc_session_stop(session);
  session_unref(session);
}

static zxc_held* free_slot(zxc_session* session) {
  int32_t i = 0;
  while (session->held[i].users > 0) i++;
  return &session->held[i];
}

/* Whether a task wants the frame, and how many frames are held when those that
 * want it have let go of the ones they wait for. */
static bool is_wanted(zxc_camera* camera, int64_t time, int32_t* held_count) {
  bool wanted = false;
  zxc_task* task;
  for (task = camera->tasks; task != NULL; task = task->next) {
    task->accepts = zxc_task_accepts(task, time);
    if (!task->accepts) continue;
    wanted = true;
    if (task->waiting != NULL &&
        ++task->waiting->leaving == task->waiting->users) {
      (*held_count)--;
    }
  }
  for (task = camera->tasks; task != NULL; task = task->next) {
    if (task->accepts && task->waiting != NULL) task->waiting->leaving = 0;
  }
  return wanted;
}

static void hand_out(zxc_camera* camera, zxc_session* session,
                     const zxc_frame* frame, void (*release)(void* buffer),
                     void* buffer, zxc_returns* returns) {
  zxc_held* held;
  zxc_task* task;
  for (task = camera->tasks; task != NULL; task = task->next) {
    if (!task->accepts || task->waiting == NULL) continue;
    task->skipped++;
    zxc_task_drop_waiting(task, returns);
  }
  held = free_slot(session);
  held->frame = *frame;
  held->session = session;
  held->release = release;
  held->buffer = buffer;
  session->held_count++;
  camera->held_count++;
  zxc_count_up(&session->refs);
  for (task = camera->tasks; task != NULL; task = task->next) {
    if (task->accepts) zxc_task_offer(task, held);
  }
}

bool zxc_session_submit(zxc_session* session, const zxc_frame* frame,
                        void (*release)(void* buffer), void* buffer) {
  zxc_camera* camera = session->camera;
  zxc_returns returns = {0};
  const int64_t now = zxc_now();
  bool taken = false;
  bool disposed;
  zxc_mutex_lock(&camera->lock);
  disposed = camera->disposed;
  if (camera->session == session) {
    int32_t held_count = session->held_count;
    zxc_frame numbered = *frame;
    numbered.struct_size = (uint32_t)sizeof numbered;
    numbered.sequence = camera->sequence++;
    if (numbered.time_ns == 0) numbered.time_ns = now;
    if (numbered.time_ns < camera->last_time) restart_clock(camera);
    if (camera->last_time != 0) {
      camera->gap = numbered.time_ns - camera->last_time;
    }
    camera->last_time = numbered.time_ns;
    zxc_window_add(&camera->arrivals, (zxc_sample){now, 0, 0});
    if (is_wanted(camera, numbered.time_ns, &held_count)) {
      if (held_count < session->max_frames) {
        hand_out(camera, session, &numbered, release, buffer, &returns);
        taken = true;
      } else {
        camera->lost++;
      }
    }
  }
  zxc_mutex_unlock(&camera->lock);
  zxc_return_all(&returns);
  if (!taken) release(buffer);
  return !disposed;
}

bool zxc_session_submit_copy(zxc_session* session, const zxc_frame* frame) {
  zxc_camera* camera = session->camera;
  zxc_frame* copy = zxc_frame_copy(frame);
  bool disposed;
  if (copy != NULL) return zxc_session_submit(session, copy, zxc_free, copy);
  zxc_mutex_lock(&camera->lock);
  disposed = camera->disposed;
  if (camera->session == session) camera->lost++;
  zxc_mutex_unlock(&camera->lock);
  return !disposed;
}

bool zxc_session_is_disposed(zxc_session* session) {
  zxc_camera* camera = session->camera;
  bool disposed;
  zxc_mutex_lock(&camera->lock);
  disposed = camera->disposed;
  zxc_mutex_unlock(&camera->lock);
  return disposed;
}

bool zxc_frame_is_sound(const zxc_frame* frame) {
  const bool packed =
      frame->format == ZXC_FORMAT_RGBA || frame->format == ZXC_FORMAT_BGRA;
  const int32_t plane_count =
      packed || frame->format == ZXC_FORMAT_GRAY ? 1 : 3;
  int32_t i;
  if (frame->format < ZXC_FORMAT_GRAY || frame->format > ZXC_FORMAT_BGRA ||
      frame->width < 1 || frame->width > ZXC_MAX_IMAGE_SIDE ||
      frame->height < 1 || frame->height > ZXC_MAX_IMAGE_SIDE ||
      frame->plane_count != plane_count) {
    return false;
  }
  for (i = 0; i < plane_count; i++) {
    const zxc_plane* plane = &frame->planes[i];
    const int32_t half = i == 0 ? 1 : 2;
    const int32_t width = (frame->width + half - 1) / half;
    const int32_t height = (frame->height + half - 1) / half;
    /* A packed pixel is 4 bytes, and those of a row do not reach into the
     * next one. */
    if (plane->data == NULL || plane->width != width ||
        plane->height != height ||
        (packed ? plane->pixel_stride != 4 : plane->pixel_stride < 1) ||
        plane->row_stride < (int64_t)(width - 1) * plane->pixel_stride +
                                (packed ? 4 : 1)) {
      return false;
    }
  }
  return true;
}

/* The bytes of a plane, up to the last pixel. */
static size_t plane_size(const zxc_plane* plane) {
  return (size_t)(plane->height - 1) * (size_t)plane->row_stride +
         (size_t)(plane->width - 1) * (size_t)plane->pixel_stride + 1;
}

/* The bytes of the first plane of a packed format, up to the last pixel. */
static size_t packed_size(const zxc_frame* frame) {
  const size_t last =
      frame->format == ZXC_FORMAT_RGBA || frame->format == ZXC_FORMAT_BGRA ? 3
                                                                           : 0;
  return plane_size(&frame->planes[0]) + last;
}

zxc_frame* zxc_frame_copy(const zxc_frame* frame) {
  const zxc_plane* planes = frame->planes;
  size_t sizes[2] = {0, 0}; /* Of U and V. */
  size_t starts[2];
  size_t first, total;
  bool interleaved = false;
  uint8_t* pixels;
  zxc_frame* copy;
  int32_t i;
  if (!zxc_frame_is_sound(frame)) return NULL;
  first = packed_size(frame);
  starts[0] = starts[1] = total = first;
  if (frame->plane_count == 3) {
    const ptrdiff_t apart = planes[2].data - planes[1].data;
    sizes[0] = plane_size(&planes[1]);
    sizes[1] = plane_size(&planes[2]);
    interleaved = planes[1].pixel_stride == 2 && planes[2].pixel_stride == 2 &&
                  planes[1].row_stride == planes[2].row_stride &&
                  (apart == 1 || apart == -1);
    if (interleaved) {
      /* One block, which the one that comes first begins. */
      starts[0] += apart < 0 ? 1 : 0;
      starts[1] += apart < 0 ? 0 : 1;
      total += sizes[0] + 1;
    } else {
      starts[1] += sizes[0];
      total += sizes[0] + sizes[1];
    }
  }
  copy = zxc_alloc(sizeof *copy + total);
  if (copy == NULL) return NULL;
  pixels = (uint8_t*)(copy + 1);
  *copy = *frame;
  copy->struct_size = (uint32_t)sizeof *copy;
  copy->native_buffer = NULL;
  memcpy(pixels, planes[0].data, first);
  copy->planes[0].data = pixels;
  if (interleaved) {
    const zxc_plane* earlier = &planes[starts[0] < starts[1] ? 1 : 2];
    memcpy(pixels + first, earlier->data, sizes[0] + 1);
  }
  for (i = 1; i < frame->plane_count; i++) {
    if (!interleaved) {
      memcpy(pixels + starts[i - 1], planes[i].data, sizes[i - 1]);
    }
    copy->planes[i].data = pixels + starts[i - 1];
  }
  return copy;
}
