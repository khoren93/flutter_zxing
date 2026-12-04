// Everything at once, for the sanitizers: a camera as fast as it can, tasks
// that come and go, an app that changes its mind, isolates that are killed.
#include "check.h"
#include "zxc_internal.h"

enum { BUFFERS = 24, ROUNDS = 30, NATIVE = 3, ISOLATES = 2 };

static zxc_mutex lock = ZXC_MUTEX_INIT;
static int32_t in_use[BUFFERS];
static int32_t destroyed;
static int32_t created;
static int32_t threads;
static bool over;

static int32_t read(const int32_t* value) {
  zxc_mutex_lock(&lock);
  const int32_t v = *value;
  zxc_mutex_unlock(&lock);
  return v;
}

static void add(int32_t* value, int32_t count) {
  zxc_mutex_lock(&lock);
  *value += count;
  zxc_mutex_unlock(&lock);
}

static bool is_over(void) {
  zxc_mutex_lock(&lock);
  const bool v = over;
  zxc_mutex_unlock(&lock);
  return v;
}

static void set_over(bool value) {
  zxc_mutex_lock(&lock);
  over = value;
  zxc_mutex_unlock(&lock);
}

static bool post(int64_t port, void* message) {
  (void)port;
  (void)message;
  return true;
}

static unsigned next(unsigned* state) {
  *state = *state * 1103515245 + 12345;
  return *state >> 16;
}

static void spin(int64_t nanoseconds) {
  const int64_t end = zxc_now() + nanoseconds;
  while (zxc_now() < end) {
  }
}

// Reads a frame, whose pixels all have the value of its sequence while it is
// valid.
static void look(const zxc_frame* frame) {
  const uint8_t first = frame->planes[0].data[0];
  const uint8_t last = frame->planes[0].data[63];
  CHECK(first == last && first != 0xff);
}

typedef struct worker {
  zxc_processor base;
  unsigned state;
} worker;

static void process(zxc_processor* self, const zxc_frame* frame,
                    zxc_context* context) {
  worker* me = (worker*)self;
  look(frame);
  spin(next(&me->state) % 60000);
  look(frame);
  for (unsigned i = next(&me->state) % 3; i > 0; i--) {
    context->emit(context, &frame->sequence, sizeof frame->sequence);
  }
  if (next(&me->state) % 8 == 0) context->fail(context, "now and then");
}

static void message(zxc_processor* self, const void* data, size_t size,
                    zxc_context* context) {
  (void)self;
  if (size > 2) context->fail(context, (const char*)data);
}

static void destroy(zxc_processor* self) {
  add(&destroyed, 1);
  free(self);
}

static zxc_processor* create(unsigned state) {
  worker* w = calloc(1, sizeof *w);
  w->base.abi_version = ZXC_ABI_VERSION;
  w->base.struct_size = sizeof w->base;
  w->base.destroy = destroy;
  w->base.process = process;
  w->base.message = message;
  w->state = state;
  add(&created, 1);
  return &w->base;
}

// Platforms.

static uint8_t pixels[BUFFERS][64];

static void release(void* argument) {
  const ptrdiff_t i = (int32_t*)argument - in_use;
  memset(pixels[i], 0xff, sizeof pixels[i]);
  add(&in_use[i], -1);
}

// Frames from one thread, which also starts and stops.
static void run_camera(void* argument) {
  zxc_session* session = argument;
  unsigned state = 7;
  zxc_session_start(session, 5);
  while (!is_over()) {
    int32_t i = 0;
    zxc_frame frame = {0};
    const unsigned roll = next(&state) % 200;
    if (roll == 0) {
      zxc_session_stop(session);
    } else if (roll < 5) {
      zxc_session_start(session, 1 + (int32_t)(roll % 8));
    }
    while (i < BUFFERS && read(&in_use[i]) > 0) i++;
    CHECK(i < BUFFERS);
    if (i == BUFFERS) break;
    memset(pixels[i], (int)(next(&state) % 200), sizeof pixels[i]);
    add(&in_use[i], 1);
    frame.format = ZXC_FORMAT_GRAY;
    frame.width = 8;
    frame.height = 8;
    frame.plane_count = 1;
    frame.planes[0] = (zxc_plane){pixels[i], 8, 8, 8, 1};
    zxc_session_submit(session, &frame, release, &in_use[i]);
    spin(next(&state) % 20000);
  }
  zxc_session_end(session);
  add(&threads, -1);
}

// An isolate: takes frames, and dies with one in work half of the time.
static void run_isolate(void* argument) {
  zxc_task* task = argument;
  unsigned state = 9;
  if (zxc_task_attach(task, 1)) {
    for (int32_t i = 0; i < 40 && !is_over(); i++) {
      const zxc_frame* frame = zxc_task_take_frame(task);
      if (frame == NULL) {
        spin(5000);
        continue;
      }
      look(frame);
      spin(next(&state) % 60000);
      look(frame);
      if (i > 30 && next(&state) % 2 == 0) break;
      zxc_task_finish_frame(task, false);
    }
  }
  zxc_task_detach(task);
  add(&threads, -1);
}

static void take_all(zxc_task* task) {
  zxc_result result;
  for (;;) {
    const int32_t took = zxc_task_take_result(task, &result);
    if (took != ZXC_TOOK_RESULT && took != ZXC_TOOK_ERROR) return;
    zxc_free(result.data);
  }
}

static void run_thread(void (*run)(void*), void* argument) {
  add(&threads, 1);
  CHECK(zxc_thread_start(run, argument));
}

static void round_of(unsigned* state) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_task* tasks[NATIVE + 1 + ISOLATES];
  const int32_t count = NATIVE + 1 + ISOLATES;
  zxc_camera_stats camera_stats;
  zxc_task_stats task_stats;
  set_over(false);
  run_thread(run_camera, zxc_session_create(camera));
  for (int32_t i = 0; i < count; i++) {
    tasks[i] = zxc_task_create(camera, 2);
    if (i < NATIVE) {
      CHECK(zxc_task_run(tasks[i], create((unsigned)i)) == ZXC_OK);
    } else if (i == NATIVE) {
      const zxc_image_options options = {
          .format = ZXC_FORMAT_RGBA, .width = 5, .right = 1, .bottom = 1};
      CHECK(zxc_task_run_images(tasks[i], &options) == ZXC_OK);
    } else {
      zxc_task_expect_isolate(tasks[i]);
      run_thread(run_isolate, tasks[i]);
    }
  }
  for (int32_t step = 0; step < 4000; step++) {
    zxc_task* task = tasks[next(state) % (unsigned)count];
    switch (next(state) % 10) {
      case 0:
        zxc_task_set_enabled(task, next(state) % 4 != 0);
        break;
      case 1:
        zxc_task_set_max_rate(task, next(state) % 5000);
        break;
      case 2:
        zxc_task_send(task, "hello", 6);
        break;
      case 3:
        if (next(state) % 30 == 0) zxc_task_cancel(task);
        break;
      case 4:
        zxc_task_get_stats(task, &task_stats);
        zxc_camera_get_stats(camera, &camera_stats);
        CHECK(camera_stats.held <= 2 * ZXC_MAX_FRAMES);
        break;
      default:
        take_all(task);
        break;
    }
    spin(next(state) % 20000);
  }
  // What is first to go differs.
  if (next(state) % 2 == 0) {
    set_over(true);
    while (read(&threads) > 0) spin(10000);
  }
  const unsigned order = next(state) % 3;
  if (order == 0) zxc_camera_dispose(camera);
  if (order == 1) zxc_camera_release(camera);
  for (int32_t i = 0; i < count; i++) zxc_task_release(tasks[i]);
  if (order != 1) zxc_camera_release(camera);
  set_over(true);
  while (read(&threads) > 0) spin(10000);
  while (read(&destroyed) < read(&created)) spin(10000);
  for (int32_t i = 0; i < BUFFERS; i++) {
    const int64_t patience = zxc_now() + 5000000000;
    while (read(&in_use[i]) > 0 && zxc_now() < patience) {
    }
    CHECK(read(&in_use[i]) == 0);
  }
}

// Threads take and give back large blocks at once.
enum { POOL_THREADS = 4, POOL_ROUNDS = 2000 };

static zxc_mutex pool_lock;
static zxc_cond pool_done;
static int32_t pool_left;

static void use_the_pool(void* argument) {
  (void)argument;
  for (int32_t i = 0; i < POOL_ROUNDS; i++) {
    const size_t size = (size_t)(256 + (i % 3) * 64) * 1024;
    uint8_t* block = zxc_alloc(size);
    CHECK(block != NULL);
    block[0] = 1;
    block[size - 1] = 2;
    zxc_free(block);
    if (i % 500 == 0) zxc_pool_trim();
  }
  zxc_mutex_lock(&pool_lock);
  pool_left--;
  zxc_cond_signal(&pool_done);
  zxc_mutex_unlock(&pool_lock);
}

static void shares_the_pool(void) {
  zxc_mutex_init(&pool_lock);
  zxc_cond_init(&pool_done);
  pool_left = POOL_THREADS;
  for (int32_t i = 0; i < POOL_THREADS; i++) {
    CHECK(zxc_thread_start(use_the_pool, NULL));
  }
  zxc_mutex_lock(&pool_lock);
  while (pool_left > 0) zxc_cond_wait(&pool_done, &pool_lock);
  zxc_mutex_unlock(&pool_lock);
  zxc_pool_trim();
}

int main(void) {
  unsigned state = 1;
  shares_the_pool();
  for (int32_t i = 0; i < ROUNDS; i++) round_of(&state);
  CHECK(destroyed == created);
  return finish();
}
