// Cameras, sessions and tasks.
#include "check.h"
#include "zxc_internal.h"

// Dart: ports that count their messages.

enum { PORTS = 16 };

static zxc_mutex dart_lock = ZXC_MUTEX_INIT;
static zxc_cond dart_wake;
static int32_t posted[PORTS];

static bool post(int64_t port, void* message) {
  zxc_mutex_lock(&dart_lock);
  CHECK(port > 0 && port < PORTS);
  CHECK(*(int32_t*)message == 0);
  posted[port]++;
  zxc_cond_signal(&dart_wake);
  zxc_mutex_unlock(&dart_lock);
  return true;
}

// Waits for a message, and takes it.
static void wait_for(int64_t port) {
  zxc_mutex_lock(&dart_lock);
  while (posted[port] == 0) zxc_cond_wait(&dart_wake, &dart_lock);
  posted[port]--;
  zxc_mutex_unlock(&dart_lock);
}

static int32_t messages(int64_t port) {
  zxc_mutex_lock(&dart_lock);
  const int32_t count = posted[port];
  zxc_mutex_unlock(&dart_lock);
  return count;
}

// Waits for a result, and takes it.
static int32_t take(zxc_task* task, zxc_result* result) {
  int32_t took = zxc_task_take_result(task, result);
  while (took == ZXC_TOOK_NOTHING) {
    wait_for(task->port);
    took = zxc_task_take_result(task, result);
  }
  return took;
}

static bool took_text(zxc_task* task, int32_t kind, const char* text) {
  zxc_result result = {0};
  const bool same =
      take(task, &result) == kind && result.size == (int64_t)strlen(text) &&
      (result.data == NULL || memcmp(result.data, text, strlen(text)) == 0);
  zxc_free(result.data);
  return same;
}

static uint64_t took_sequence(zxc_task* task) {
  zxc_result result = {0};
  CHECK(take(task, &result) == ZXC_TOOK_RESULT);
  zxc_free(result.data);
  return result.sequence;
}

static bool took_end(zxc_task* task) {
  zxc_result result;
  return take(task, &result) == ZXC_TOOK_END;
}

// A platform: buffers that count what is done with them.

typedef struct buffer {
  uint8_t pixels[16 * 8];
  int32_t released;
} buffer;

static zxc_mutex platform_lock = ZXC_MUTEX_INIT;

static void release(void* argument) {
  zxc_mutex_lock(&platform_lock);
  ((buffer*)argument)->released++;
  zxc_mutex_unlock(&platform_lock);
}

static int32_t released(buffer* b) {
  zxc_mutex_lock(&platform_lock);
  const int32_t count = b->released;
  zxc_mutex_unlock(&platform_lock);
  return count;
}

static void wait_released(buffer* b) {
  while (released(b) == 0) {
  }
}

static void submit_at(zxc_session* session, buffer* b, int64_t time) {
  zxc_frame frame = {0};
  frame.format = ZXC_FORMAT_GRAY;
  frame.width = 16;
  frame.height = 8;
  frame.rotation = 90;
  frame.mirrored = 1;
  frame.color_matrix = ZXC_MATRIX_BT709;
  frame.time_ns = time;
  frame.plane_count = 1;
  frame.planes[0] = (zxc_plane){b->pixels, 16, 8, 16, 1};
  b->released = 0;
  zxc_session_submit(session, &frame, release, b);
}

static void submit(zxc_session* session, buffer* b) {
  submit_at(session, b, 0);
}

// A processor whose calls the test starts and lets end.

typedef struct gate {
  zxc_mutex lock;
  zxc_cond changed;
  int32_t entered;
  int32_t open;
  int32_t destroyed;
  int32_t emits;        // Results per frame.
  const char* failure;  // Of process.
  const zxc_frame* frame;
  char last_message[16];
} gate;

typedef struct gated {
  zxc_processor base;
  gate* g;
} gated;

static void enter(gate* g) {
  zxc_mutex_lock(&g->lock);
  g->entered++;
  zxc_cond_signal(&g->changed);
  while (g->open == 0) zxc_cond_wait(&g->changed, &g->lock);
  g->open--;
  zxc_mutex_unlock(&g->lock);
}

// Waits until the processor is in a call.
static void wait_entered(gate* g) {
  zxc_mutex_lock(&g->lock);
  while (g->entered == 0) zxc_cond_wait(&g->changed, &g->lock);
  g->entered--;
  zxc_mutex_unlock(&g->lock);
}

// Lets calls end.
static void let(gate* g, int32_t calls) {
  zxc_mutex_lock(&g->lock);
  g->open += calls;
  zxc_cond_signal(&g->changed);
  zxc_mutex_unlock(&g->lock);
}

static void gated_process(zxc_processor* self, const zxc_frame* frame,
                          zxc_context* context) {
  gate* g = ((gated*)self)->g;
  CHECK(context->struct_size == sizeof *context);
  CHECK(frame->struct_size == sizeof *frame);
  g->frame = frame;
  enter(g);
  for (int32_t i = 0; i < g->emits; i++) {
    context->emit(context, &frame->sequence, sizeof frame->sequence);
  }
  if (g->failure != NULL) context->fail(context, g->failure);
}

static void gated_message(zxc_processor* self, const void* data, size_t size,
                          zxc_context* context) {
  gate* g = ((gated*)self)->g;
  context->emit(context, "ignored", 7);
  memcpy(g->last_message, data, size);
  g->last_message[size] = 0;
  context->fail(context, g->last_message);
}

static void gated_destroy(zxc_processor* self) {
  gate* g = ((gated*)self)->g;
  zxc_mutex_lock(&g->lock);
  g->destroyed++;
  zxc_mutex_unlock(&g->lock);
  free(self);
}

static int32_t read_destroyed(gate* g) {
  zxc_mutex_lock(&g->lock);
  const int32_t destroyed = g->destroyed;
  zxc_mutex_unlock(&g->lock);
  return destroyed;
}

static gated* gated_create(gate* g) {
  gated* p = calloc(1, sizeof *p);
  memset(g, 0, sizeof *g);
  zxc_mutex_init(&g->lock);
  zxc_cond_init(&g->changed);
  p->base.abi_version = ZXC_ABI_VERSION;
  p->base.struct_size = sizeof p->base;
  p->base.destroy = gated_destroy;
  p->base.process = gated_process;
  p->base.message = gated_message;
  p->g = g;
  return p;
}

// A camera with a session and a processor.
typedef struct setup {
  zxc_camera* camera;
  zxc_session* session;
  zxc_task* task;
  gate g;
} setup;

static void start(setup* s, int32_t max_frames) {
  memset(posted, 0, sizeof posted);
  s->camera = zxc_camera_create(post);
  s->session = zxc_session_create(s->camera);
  s->task = zxc_task_create(s->camera, 1);
  zxc_session_start(s->session, max_frames);
  CHECK(zxc_task_run(s->task, &gated_create(&s->g)->base) == ZXC_OK);
}

static void stop(setup* s) {
  zxc_task_cancel(s->task);
  let(&s->g, 100);
  zxc_result result;
  int32_t took;
  while ((took = take(s->task, &result)) != ZXC_TOOK_END) {
    zxc_free(result.data);
  }
  CHECK(s->g.destroyed == 1);
  zxc_task_release(s->task);
  zxc_session_end(s->session);
  zxc_camera_release(s->camera);
}

static zxc_task_stats stats_of(zxc_task* task) {
  zxc_task_stats stats;
  zxc_task_get_stats(task, &stats);
  return stats;
}

static void processes_a_frame_without_a_copy(void) {
  setup s;
  buffer b;
  zxc_result result = {0};
  start(&s, 2);
  s.g.emits = 1;
  submit_at(s.session, &b, zxc_now());
  wait_entered(&s.g);
  CHECK(s.g.frame->planes[0].data == b.pixels);
  CHECK(released(&b) == 0);
  let(&s.g, 1);
  CHECK(take(s.task, &result) == ZXC_TOOK_RESULT);
  CHECK(result.size == sizeof(uint64_t) && *result.data == 0);
  CHECK(result.frame_width == 16 && result.frame_height == 8);
  CHECK(result.rotation == 90 && result.mirrored == 1);
  CHECK(result.crop_width == 16 && result.crop_height == 8);
  CHECK(result.time_ns > 0 && result.sequence == 0);
  zxc_free(result.data);
  wait_released(&b);
  CHECK(released(&b) == 1);
  const zxc_task_stats stats = stats_of(s.task);
  CHECK(stats.processed == 1 && stats.skipped == 0 && stats.failed == 0);
  CHECK(stats.processing_ns > 0 && stats.latency_ns >= stats.processing_ns);
  zxc_camera_stats all;
  zxc_camera_get_stats(s.camera, &all);
  CHECK(all.delivered == 1 && all.lost == 0 && all.held == 0);
  stop(&s);
}

static void replaces_the_waiting_frame(void) {
  setup s;
  buffer b[4];
  start(&s, 4);
  s.g.emits = 1;
  submit(s.session, &b[0]);
  wait_entered(&s.g);
  submit(s.session, &b[1]);
  submit(s.session, &b[2]);
  CHECK(released(&b[1]) == 1);
  submit(s.session, &b[3]);
  CHECK(released(&b[2]) == 1);
  CHECK(released(&b[0]) == 0 && released(&b[3]) == 0);
  let(&s.g, 2);
  CHECK(took_sequence(s.task) == 0);
  CHECK(took_sequence(s.task) == 3);
  CHECK(stats_of(s.task).skipped == 2);
  stop(&s);
}

// Two slow tasks with one frame each, and room for two: the third is lost, and
// the fast task keeps the frame it waits for.
static void keeps_buffers_for_the_camera(void) {
  setup s;
  gate other;
  buffer b[4];
  zxc_camera_stats stats;
  start(&s, 2);
  zxc_task* task = zxc_task_create(s.camera, 2);
  submit(s.session, &b[0]);
  wait_entered(&s.g);
  CHECK(zxc_task_run(task, &gated_create(&other)->base) == ZXC_OK);
  submit(s.session, &b[1]);
  wait_entered(&other);
  zxc_camera_get_stats(s.camera, &stats);
  CHECK(stats.held == 2 && stats.lost == 0);
  submit(s.session, &b[2]);
  CHECK(released(&b[2]) == 1 && released(&b[1]) == 0);
  zxc_camera_get_stats(s.camera, &stats);
  CHECK(stats.held == 2 && stats.lost == 1 && stats.delivered == 3);
  // The other task is done with the frame the first waits for: that one's
  // place is taken, and no more are held.
  let(&other, 1);
  while (stats_of(task).processed == 0) {
  }
  submit(s.session, &b[3]);
  wait_entered(&other);
  CHECK(released(&b[1]) == 1 && released(&b[3]) == 0);
  zxc_camera_get_stats(s.camera, &stats);
  CHECK(stats.held == 2 && stats.lost == 1);
  zxc_task_cancel(task);
  let(&other, 1);
  CHECK(took_end(task));
  zxc_task_release(task);
  stop(&s);
}

static void keeps_the_rate(void) {
  static const struct {
    double camera, rate;
    int32_t at_least, at_most;
  } cases[] = {
      {30, 30, 298, 300}, {30, 29.9, 296, 300}, {30, 15, 149, 151},
      {30, 20, 199, 201}, {30, 10, 99, 101},    {30, 1, 10, 11},
      {60, 24, 239, 241}, {30, 1000, 300, 300}, {30, 0.01, 1, 1},
      {30, 1e-300, 1, 1}, {30, 0, 300, 300},    {30, -1, 300, 300},
  };
  for (size_t i = 0; i < sizeof cases / sizeof cases[0]; i++) {
    zxc_camera* camera = zxc_camera_create(post);
    zxc_session* session = zxc_session_create(camera);
    zxc_task* task = zxc_task_create(camera, 1);
    buffer b;
    int32_t count = 0;
    unsigned noise = 1;
    zxc_session_start(session, 2);
    zxc_task_set_max_rate(task, cases[i].rate);
    zxc_task_expect_isolate(task);
    CHECK(zxc_task_attach(task, 2));
    for (int32_t f = 0; f < 10 * (int32_t)cases[i].camera; f++) {
      // Up to 2 ms early or late.
      noise = noise * 1103515245 + 12345;
      const int64_t jitter = (int64_t)(noise >> 8) % 4000000 - 2000000;
      submit_at(session, &b,
                (int64_t)(f * 1e9 / cases[i].camera) + 1000000000 + jitter);
      if (zxc_task_take_frame(task) != NULL) {
        count++;
        zxc_task_finish_frame(task, false);
      }
    }
    if (count < cases[i].at_least || count > cases[i].at_most) {
      fprintf(stderr, "%g of %g: %d\n", cases[i].rate, cases[i].camera, count);
      failures++;
    }
    // Opened again, with another clock.
    zxc_session_stop(session);
    zxc_session_start(session, 2);
    submit_at(session, &b, 1000);
    CHECK(zxc_task_take_frame(task) != NULL);
    zxc_task_detach(task);
    zxc_task_release(task);
    zxc_session_end(session);
    zxc_camera_release(camera);
  }
}

// A camera whose frames an isolate takes at once.
typedef struct taker {
  zxc_camera* camera;
  zxc_session* session;
  zxc_task* task;
  buffer b;
} taker;

static void taker_start(taker* t, double rate) {
  t->camera = zxc_camera_create(post);
  t->session = zxc_session_create(t->camera);
  t->task = zxc_task_create(t->camera, 1);
  zxc_session_start(t->session, 2);
  zxc_task_set_max_rate(t->task, rate);
  zxc_task_expect_isolate(t->task);
  CHECK(zxc_task_attach(t->task, 2));
}

static bool takes(taker* t, int64_t milliseconds) {
  submit_at(t->session, &t->b, 1000000000 + milliseconds * 1000000);
  if (zxc_task_take_frame(t->task) == NULL) return false;
  zxc_task_finish_frame(t->task, false);
  return true;
}

static void taker_stop(taker* t) {
  zxc_task_detach(t->task);
  zxc_task_release(t->task);
  zxc_session_end(t->session);
  zxc_camera_release(t->camera);
}

static void survives_wrong_times(void) {
  static const int64_t jumps[] = {-50000, 60000};
  for (int32_t i = 0; i < 2; i++) {
    taker t;
    int32_t count = 0;
    taker_start(&t, 10);
    // One frame of a time that is far off, and the same clock on.
    for (int64_t f = 0; f < 300; f++) {
      const int64_t jump = f == 100 ? jumps[i] : 0;
      count += takes(&t, 60000 + f * 100 / 3 + jump);
    }
    CHECK(count >= 100 && count <= 104);
    // The clock jumps, and stays there.
    count = 0;
    for (int64_t f = 0; f < 300; f++) {
      count += takes(&t, 80000 + f * 100 / 3 + jumps[i]);
    }
    CHECK(count >= 99 && count <= 101);
    taker_stop(&t);
  }
}

static void does_not_make_up_for_a_stall(void) {
  taker t;
  int64_t last = -1000;
  taker_start(&t, 2);
  for (int64_t time = 0; time < 5000; time += 33) {
    if (time > 1050 && time < 1950) continue;
    if (!takes(&t, time)) continue;
    CHECK(time - last > 400);
    last = time;
  }
  taker_stop(&t);
}

static void keeps_the_rate_when_it_is_set_again(void) {
  taker t;
  int32_t count = 0;
  taker_start(&t, 5);
  for (int64_t f = 0; f < 300; f++) {
    zxc_task_set_max_rate(t.task, 5);
    count += takes(&t, f * 100 / 3);
  }
  CHECK(count == 50);
  // Between two rates, as with a slider.
  count = 0;
  for (int64_t f = 300; f < 600; f++) {
    zxc_task_set_max_rate(t.task, 5);
    zxc_task_set_max_rate(t.task, 0.01);
    zxc_task_set_max_rate(t.task, 0);
    zxc_task_set_max_rate(t.task, 5);
    count += takes(&t, f * 100 / 3);
  }
  CHECK(count == 50);
  // From slow to fast, at once.
  zxc_task_set_max_rate(t.task, 0.001);
  for (int64_t f = 600; f < 660; f++) takes(&t, f * 100 / 3);
  CHECK(!takes(&t, 22000));
  zxc_task_set_max_rate(t.task, 0);
  CHECK(takes(&t, 22033));
  CHECK(takes(&t, 22066));
  taker_stop(&t);
}

static void keeps_the_results_of_eight_frames(void) {
  setup s;
  buffer b;
  zxc_result result;
  start(&s, 2);
  s.g.emits = 3;
  for (int32_t i = 0; i < 10; i++) {
    submit(s.session, &b);
    wait_entered(&s.g);
    let(&s.g, 1);
    wait_released(&b);
  }
  CHECK(stats_of(s.task).results_lost == 6);
  for (uint64_t i = 0; i < 24; i++) {
    CHECK(took_sequence(s.task) == 2 + i / 3);
  }
  CHECK(zxc_task_take_result(s.task, &result) == ZXC_TOOK_NOTHING);
  // One message, however many results.
  CHECK(messages(1) == 1);
  stop(&s);
}

static void reports_errors(void) {
  setup s;
  buffer b;
  start(&s, 2);
  s.g.emits = 1;
  s.g.failure = "failed";
  submit(s.session, &b);
  let(&s.g, 1);
  CHECK(took_sequence(s.task) == 0);
  CHECK(took_text(s.task, ZXC_TOOK_ERROR, "failed"));
  while (stats_of(s.task).processed == 0) {
  }
  CHECK(stats_of(s.task).failed == 1);
  stop(&s);
}

static void delivers_messages_in_order(void) {
  setup s;
  buffer b;
  start(&s, 2);
  submit(s.session, &b);
  wait_entered(&s.g);
  CHECK(zxc_task_send(s.task, "one", 3));
  CHECK(zxc_task_send(s.task, "two", 3));
  CHECK(zxc_task_send(s.task, NULL, 0));
  let(&s.g, 1);
  CHECK(took_text(s.task, ZXC_TOOK_ERROR, "one"));
  CHECK(took_text(s.task, ZXC_TOOK_ERROR, "two"));
  CHECK(took_text(s.task, ZXC_TOOK_ERROR, ""));
  // Without frames, and while it is off.
  zxc_task_set_enabled(s.task, false);
  CHECK(zxc_task_send(s.task, "three", 5));
  CHECK(took_text(s.task, ZXC_TOOK_ERROR, "three"));
  CHECK(stats_of(s.task).failed == 0);
  stop(&s);
}

static void delivers_messages_before_it_ends(void) {
  setup s;
  buffer b[2];
  start(&s, 2);
  submit(s.session, &b[0]);
  wait_entered(&s.g);
  submit(s.session, &b[1]);
  CHECK(zxc_task_send(s.task, "last", 4));
  zxc_task_cancel(s.task);
  CHECK(released(&b[1]) == 1);
  CHECK(!zxc_task_send(s.task, "late", 4));
  let(&s.g, 1);
  CHECK(took_text(s.task, ZXC_TOOK_ERROR, "last"));
  CHECK(took_end(s.task));
  CHECK(took_end(s.task));
  CHECK(s.g.destroyed == 1);
  CHECK(strcmp(s.g.last_message, "last") == 0);
  CHECK(stats_of(s.task).processed == 1);
  submit(s.session, &b[0]);
  CHECK(released(&b[0]) == 1);
  stop(&s);
}

static void gives_no_result_when_off(void) {
  setup s;
  buffer b[3];
  zxc_result result;
  start(&s, 3);
  s.g.emits = 1;
  submit(s.session, &b[0]);
  wait_entered(&s.g);
  submit(s.session, &b[1]);
  CHECK(zxc_task_set_enabled(s.task, false) == 2);
  CHECK(released(&b[1]) == 1);
  submit(s.session, &b[2]);
  CHECK(released(&b[2]) == 1);
  let(&s.g, 1);
  wait_released(&b[0]);
  CHECK(zxc_task_take_result(s.task, &result) == ZXC_TOOK_NOTHING);
  CHECK(zxc_task_set_enabled(s.task, true) == 2);
  submit(s.session, &b[0]);
  let(&s.g, 1);
  CHECK(took_sequence(s.task) == 3);
  wait_released(&b[0]);
  // Results that nobody has taken yet go, too.
  submit(s.session, &b[0]);
  let(&s.g, 1);
  wait_released(&b[0]);
  CHECK(zxc_task_set_enabled(s.task, false) == 5);
  CHECK(zxc_task_take_result(s.task, &result) == ZXC_TOOK_NOTHING);
  CHECK(stats_of(s.task).results_lost == 0);
  CHECK(stats_of(s.task).skipped == 0);
  stop(&s);
}

static int32_t run_once(zxc_camera* camera, zxc_processor* processor) {
  zxc_task* task = zxc_task_create(camera, 2);
  const int32_t error = zxc_task_run(task, processor);
  zxc_task_release(task);
  return error;
}

static void refuses_what_it_cannot_run(void) {
  setup s;
  gate g;
  start(&s, 2);
  CHECK(run_once(s.camera, NULL) == ZXC_ERROR_NULL);

  gated* p = gated_create(&g);
  p->base.abi_version++;
  CHECK(run_once(s.camera, &p->base) == ZXC_ERROR_ABI);
  CHECK(g.destroyed == 1);

  p = gated_create(&g);
  p->base.struct_size--;
  CHECK(run_once(s.camera, &p->base) == ZXC_ERROR_INVALID);
  CHECK(g.destroyed == 1);

  p = gated_create(&g);
  p->base.process = NULL;
  CHECK(run_once(s.camera, &p->base) == ZXC_ERROR_INVALID);
  CHECK(g.destroyed == 1);

  p = gated_create(&g);
  p->base.destroy = NULL;
  CHECK(run_once(s.camera, &p->base) == ZXC_ERROR_INVALID);
  free(p);

  // One that runs already, which stays alive.
  CHECK(run_once(s.camera, s.task->processor) == ZXC_ERROR_IN_USE);
  CHECK(s.g.destroyed == 0);

  zxc_task* task = zxc_task_create(s.camera, 2);
  zxc_task_cancel(task);
  p = gated_create(&g);
  CHECK(zxc_task_run(task, &p->base) == ZXC_ERROR_ENDED);
  CHECK(g.destroyed == 1);
  CHECK(!zxc_task_attach(task, 3));
  CHECK(took_end(task));
  zxc_task_release(task);
  stop(&s);
}

// A processor made with a later header, which has more fields.
static void takes_larger_processors(void) {
  setup s;
  gate g;
  start(&s, 2);
  gated* p = gated_create(&g);
  p->base.struct_size += 8;
  CHECK(run_once(s.camera, &p->base) == ZXC_OK);
  stop(&s);
  while (read_destroyed(&g) == 0) {
  }
}

static void is_given_something_to_do_once(void) {
  const zxc_image_options options = {
      .format = ZXC_FORMAT_RGB, .right = 1, .bottom = 1};
  setup s;
  gate g;
  buffer b;
  start(&s, 2);
  gated* p = gated_create(&g);
  CHECK(zxc_task_run(s.task, &p->base) == ZXC_ERROR_IN_USE);
  CHECK(zxc_task_run_images(s.task, &options) == ZXC_ERROR_IN_USE);
  CHECK(!zxc_task_attach(s.task, 3));
  // The first goes on, and does not wait for its results to be taken.
  s.g.emits = 1;
  let(&s.g, 2);
  for (int32_t i = 0; i < 2; i++) {
    submit(s.session, &b);
    wait_released(&b);
  }
  CHECK(took_sequence(s.task) == 0);

  zxc_task* task = zxc_task_create(s.camera, 2);
  zxc_task_expect_isolate(task);
  CHECK(zxc_task_run(task, &p->base) == ZXC_ERROR_IN_USE);
  CHECK(zxc_task_attach(task, 3));
  CHECK(!zxc_task_attach(task, 4));
  CHECK(zxc_task_run(task, &p->base) == ZXC_ERROR_IN_USE);
  zxc_task_detach(task);
  zxc_task_release(task);
  CHECK(g.destroyed == 0);
  free(p);
  stop(&s);
}

static void takes_processors_without_messages(void) {
  setup s;
  gate g;
  start(&s, 2);
  zxc_task* task = zxc_task_create(s.camera, 2);
  gated* p = gated_create(&g);
  p->base.message = NULL;
  CHECK(zxc_task_run(task, &p->base) == ZXC_OK);
  CHECK(!zxc_task_send(task, "no", 2));
  zxc_task_cancel(task);
  CHECK(took_end(task));
  zxc_task_release(task);
  stop(&s);
}

static void hands_frames_to_isolates(void) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_session* session = zxc_session_create(camera);
  zxc_task* task = zxc_task_create(camera, 1);
  zxc_result result;
  buffer b[4];
  memset(posted, 0, sizeof posted);
  zxc_session_start(session, 3);
  submit(session, &b[0]);
  CHECK(released(&b[0]) == 1);
  zxc_task_expect_isolate(task);
  CHECK(zxc_task_attach(task, 2));
  CHECK(zxc_task_take_frame(task) == NULL);

  submit(session, &b[0]);
  submit(session, &b[1]);
  CHECK(messages(2) == 1);
  const zxc_frame* frame = zxc_task_take_frame(task);
  CHECK(frame != NULL && frame->sequence == 2);
  CHECK(frame->planes[0].data == b[1].pixels);
  CHECK(zxc_task_take_frame(task) == NULL);
  // No message for a frame that comes meanwhile: the end of work tells.
  submit(session, &b[2]);
  CHECK(messages(2) == 1);
  CHECK(zxc_task_finish_frame(task, true));
  CHECK(released(&b[1]) == 1);
  submit(session, &b[3]);
  CHECK(messages(2) == 1);
  CHECK(zxc_task_take_frame(task)->sequence == 4);
  CHECK(!zxc_task_finish_frame(task, false));
  submit(session, &b[0]);
  CHECK(messages(2) == 2);
  const zxc_task_stats stats = stats_of(task);
  CHECK(stats.processed == 2 && stats.failed == 1 && stats.skipped == 2);
  CHECK(stats.results_lost == 0);
  zxc_task_add_lost(task);
  CHECK(stats_of(task).results_lost == 1);

  // The isolate is killed.
  CHECK(zxc_task_take_frame(task) != NULL);
  submit(session, &b[1]);
  zxc_task_detach(task);
  CHECK(released(&b[0]) == 1 && released(&b[1]) == 1);
  CHECK(zxc_task_take_result(task, &result) == ZXC_TOOK_END);
  CHECK(messages(1) == 0);
  // Whoever started it may let go of it too, not knowing that it has.
  zxc_task_detach(task);
  CHECK(stats_of(task).processed == 2);
  zxc_task_release(task);
  zxc_session_end(session);
  zxc_camera_release(camera);
}

// The camera is disposed of while an isolate reads a frame.
static void outlives_what_it_serves(void) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_session* session = zxc_session_create(camera);
  zxc_task* task = zxc_task_create(camera, 1);
  buffer b[2];
  zxc_session_start(session, 2);
  zxc_task_expect_isolate(task);
  CHECK(zxc_task_attach(task, 2));
  submit(session, &b[0]);
  const zxc_frame* frame = zxc_task_take_frame(task);
  submit(session, &b[1]);
  zxc_task_release(task);
  zxc_camera_release(camera);
  CHECK(released(&b[0]) == 0 && released(&b[1]) == 1);
  submit(session, &b[1]);
  CHECK(released(&b[1]) == 1);
  zxc_session_start(session, 2);
  submit(session, &b[1]);
  CHECK(released(&b[1]) == 1);
  zxc_session_end(session);
  CHECK(frame->planes[0].data == b[0].pixels);
  zxc_task_detach(task);
  CHECK(released(&b[0]) == 1);
}

// An isolate that starts when the task has gone already.
static void waits_for_isolates_that_start_late(void) {
  for (int32_t i = 0; i < 2; i++) {
    zxc_camera* camera = zxc_camera_create(post);
    zxc_task* task = zxc_task_create(camera, 1);
    zxc_task_expect_isolate(task);
    if (i == 0) zxc_task_release(task);
    zxc_camera_release(camera);
    if (i == 1) zxc_task_release(task);
    CHECK(!zxc_task_attach(task, 2));
    CHECK(zxc_task_take_frame(task) == NULL);
    zxc_task_detach(task);
  }
}

static void can_be_asked_when_disposed_of(void) {
  setup s;
  buffer b;
  zxc_frame frame = {0};
  zxc_camera_stats stats;
  start(&s, 2);
  submit(s.session, &b);
  wait_entered(&s.g);
  frame.format = ZXC_FORMAT_GRAY;
  frame.width = 16;
  frame.height = 8;
  frame.plane_count = 1;
  frame.planes[0] = (zxc_plane){b.pixels, 16, 8, 16, 1};
  CHECK(zxc_session_submit_copy(s.session, &frame));
  frame.planes[0].row_stride = -16;
  CHECK(zxc_session_submit_copy(s.session, &frame));
  CHECK(!zxc_session_is_disposed(s.session));
  zxc_camera_dispose(s.camera);
  CHECK(zxc_session_is_disposed(s.session));
  CHECK(!zxc_session_submit_copy(s.session, &frame));
  frame.planes[0].row_stride = 16;
  CHECK(!zxc_session_submit_copy(s.session, &frame));
  CHECK(!zxc_session_submit(s.session, &frame, release, &b));
  zxc_camera_get_stats(s.camera, &stats);
  CHECK(stats.delivered == 2 && stats.lost == 1 && stats.held == 1);
  stop(&s);
}

static void takes_frames_of_one_session(void) {
  setup s;
  buffer b[3];
  zxc_camera_stats stats;
  start(&s, 2);
  s.g.emits = 1;
  zxc_session* second = zxc_session_create(s.camera);
  submit(second, &b[0]);
  CHECK(released(&b[0]) == 1);
  submit(s.session, &b[0]);
  wait_entered(&s.g);
  submit(s.session, &b[1]);
  zxc_session_start(second, 1);
  CHECK(released(&b[0]) == 0 && released(&b[1]) == 1);
  submit(s.session, &b[1]);
  CHECK(released(&b[1]) == 1);
  // A stop that comes late is not that of the camera.
  zxc_session_stop(s.session);
  // What the first session still holds does not count.
  submit(second, &b[2]);
  CHECK(released(&b[2]) == 0);
  zxc_camera_get_stats(s.camera, &stats);
  CHECK(stats.held == 2 && stats.delivered == 3);
  let(&s.g, 2);
  CHECK(took_sequence(s.task) == 0);
  CHECK(took_sequence(s.task) == 2);
  zxc_session_end(second);
  stop(&s);
}

static void pauses(void) {
  setup s;
  buffer b[3];
  start(&s, 3);
  s.g.emits = 1;
  submit(s.session, &b[0]);
  wait_entered(&s.g);
  submit(s.session, &b[1]);
  zxc_session_stop(s.session);
  CHECK(released(&b[1]) == 1 && released(&b[0]) == 0);
  submit(s.session, &b[2]);
  CHECK(released(&b[2]) == 1);
  let(&s.g, 2);
  CHECK(took_sequence(s.task) == 0);
  wait_released(&b[0]);
  zxc_session_start(s.session, 3);
  submit(s.session, &b[0]);
  CHECK(took_sequence(s.task) == 2);
  CHECK(stats_of(s.task).skipped == 0);
  stop(&s);
}

static void tells_the_frame_rate(void) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_session* session = zxc_session_create(camera);
  zxc_camera_stats stats;
  buffer b;
  zxc_session_start(session, 2);
  const int64_t begin = zxc_now();
  for (int32_t i = 0; i < 11; i++) {
    while (zxc_now() < begin + i * 10000000LL) {
    }
    submit(session, &b);
  }
  zxc_camera_get_stats(camera, &stats);
  CHECK(stats.frame_rate > 70 && stats.frame_rate < 110);
  zxc_session_stop(session);
  zxc_camera_get_stats(camera, &stats);
  CHECK(stats.frame_rate == 0);
  zxc_session_end(session);
  zxc_camera_release(camera);
}

static void copies_frames(void) {
  static uint8_t memory[400];
  for (int32_t i = 0; i < 400; i++) memory[i] = (uint8_t)i;
  zxc_frame frame = {0};
  frame.format = ZXC_FORMAT_YUV420;
  frame.width = 8;
  frame.height = 4;
  frame.plane_count = 3;
  frame.planes[0] = (zxc_plane){memory, 8, 4, 10, 1};
  // Interleaved either way, and apart.
  static const int32_t u_at[] = {0, 1, 0};
  static const int32_t v_at[] = {1, 0, 100};
  static const int32_t steps[] = {2, 2, 1};
  for (int32_t i = 0; i < 3; i++) {
    const uint8_t* colors = memory + 60;
    frame.planes[1] = (zxc_plane){colors + u_at[i], 4, 2, 10, steps[i]};
    frame.planes[2] = (zxc_plane){colors + v_at[i], 4, 2, 10, steps[i]};
    zxc_frame* copy = zxc_frame_copy(&frame);
    for (int32_t p = 0; p < 3; p++) {
      const zxc_plane* from = &frame.planes[p];
      const zxc_plane* to = &copy->planes[p];
      CHECK(to->data != from->data);
      for (int32_t y = 0; y < from->height; y++) {
        for (int32_t x = 0; x < from->width; x++) {
          const int32_t at = y * from->row_stride + x * from->pixel_stride;
          CHECK(to->data[at] == from->data[at]);
        }
      }
    }
    if (i < 2) {
      CHECK(copy->planes[2].data - copy->planes[1].data ==
            frame.planes[2].data - frame.planes[1].data);
    }
    zxc_free(copy);
  }
}

static void refuses_frames_that_are_not_sound(void) {
  static const uint8_t memory[400] = {0};
  zxc_frame sound = {0};
  sound.format = ZXC_FORMAT_NV12;
  sound.width = 8;
  sound.height = 4;
  sound.plane_count = 3;
  sound.planes[0] = (zxc_plane){memory, 8, 4, 10, 1};
  sound.planes[1] = (zxc_plane){memory + 100, 4, 2, 10, 2};
  sound.planes[2] = (zxc_plane){memory + 101, 4, 2, 10, 2};
  CHECK(zxc_frame_is_sound(&sound));
  for (int32_t i = 0; i < 11; i++) {
    zxc_frame f = sound;
    switch (i) {
      case 0:
        f.format = 0;
        break;
      case 1:
        f.format = ZXC_FORMAT_RGB;
        break;
      case 2:
        f.plane_count = 2;
        break;
      case 3:
        f.planes[2].data = NULL;
        break;
      case 4:
        f.planes[1].width = 0;
        break;
      case 5:
        f.planes[0].height = 5;
        break;
      case 6:
        f.planes[0].row_stride = -10;
        break;
      case 7:
        f.planes[0].row_stride = 7;
        break;
      case 8:
        f.planes[2].pixel_stride = 0;
        break;
      case 9:
        f.width = 0;
        break;
      default:
        f.format = ZXC_FORMAT_RGBA;
        f.plane_count = 1;
        break;
    }
    CHECK(!zxc_frame_is_sound(&f));
    CHECK(zxc_frame_copy(&f) == NULL);
  }
  // Packed pixels are 4 bytes each, and a row has room for the last of them.
  zxc_frame packed = {0};
  packed.format = ZXC_FORMAT_BGRA;
  packed.width = 8;
  packed.height = 4;
  packed.plane_count = 1;
  packed.planes[0] = (zxc_plane){memory, 8, 4, 32, 4};
  CHECK(zxc_frame_is_sound(&packed));
  packed.planes[0] = (zxc_plane){memory, 8, 4, 64, 8};
  CHECK(!zxc_frame_is_sound(&packed));
  packed.planes[0] = (zxc_plane){memory, 8, 4, 32, 3};
  CHECK(!zxc_frame_is_sound(&packed));
  packed.planes[0] = (zxc_plane){memory, 8, 4, 31, 4};
  CHECK(!zxc_frame_is_sound(&packed));
}

static void submits_copies(void) {
  setup s;
  uint8_t* pixels = calloc(1, 16 * 8 * 4);
  zxc_frame frame = {0};
  frame.format = ZXC_FORMAT_RGBA;
  frame.width = 16;
  frame.height = 8;
  frame.plane_count = 1;
  frame.planes[0] = (zxc_plane){pixels, 16, 8, 64, 4};
  pixels[16 * 8 * 4 - 1] = 7;
  start(&s, 2);
  CHECK(zxc_session_submit_copy(s.session, &frame));
  free(pixels);
  wait_entered(&s.g);
  CHECK(s.g.frame->planes[0].data[16 * 8 * 4 - 1] == 7);
  stop(&s);
}

// An image is made when the last one has been taken and the next is asked for.
static void makes_images_one_at_a_time(void) {
  zxc_camera* camera = zxc_camera_create(post);
  zxc_session* session = zxc_session_create(camera);
  zxc_task* task = zxc_task_create(camera, 1);
  const zxc_image_options options = {
      .format = ZXC_FORMAT_RGB, .width = 4, .right = 0.5, .bottom = 1};
  zxc_result result = {0};
  buffer b[4];
  memset(b, 0, sizeof b);
  zxc_session_start(session, 4);
  CHECK(zxc_task_run_images(task, &options) == ZXC_OK);
  submit(session, &b[0]);
  wait_released(&b[0]);
  submit(session, &b[1]);
  submit(session, &b[2]);
  CHECK(released(&b[1]) == 1 && released(&b[2]) == 0);
  CHECK(take(task, &result) == ZXC_TOOK_RESULT);
  CHECK(result.sequence == 0 && result.size == 4 * 1 * 3);
  CHECK(result.width == 4 && result.height == 1 && result.row_stride == 12);
  CHECK(result.format == ZXC_FORMAT_RGB && result.rotation == 90);
  // RGB has the full range, whatever that of the frame's YUV.
  CHECK(result.color_matrix == ZXC_MATRIX_BT709 && result.full_range == 1);
  // The left half of a mirrored picture that is turned by 90 degrees.
  CHECK(result.frame_width == 16 && result.frame_height == 8);
  CHECK(result.crop_x == 0 && result.crop_y == 0);
  CHECK(result.crop_width == 16 && result.crop_height == 4);
  zxc_free(result.data);
  // The next one is made when it is asked for, of the last frame then.
  submit(session, &b[3]);
  CHECK(released(&b[2]) == 1);
  CHECK(took_sequence(task) == 3);
  submit(session, &b[0]);
  CHECK(took_sequence(task) == 4);
  zxc_task_cancel(task);
  CHECK(took_end(task));
  zxc_task_release(task);

  // A crop that is not there is an error of each frame.
  zxc_task* outside = zxc_task_create(camera, 2);
  const zxc_image_options nothing = {
      .format = ZXC_FORMAT_RGB, .left = 2, .right = 3, .bottom = 1};
  CHECK(zxc_task_run_images(outside, &nothing) == ZXC_OK);
  submit(session, &b[0]);
  CHECK(
      took_text(outside, ZXC_TOOK_ERROR, "the crop is outside of the picture"));
  zxc_task_release(outside);
  zxc_session_end(session);
  zxc_camera_release(camera);
}

// Large blocks of results are kept for the next of the same size, while there
// is a camera.
static void keeps_large_blocks(void) {
  const size_t large = 1024 * 1024;
  zxc_camera* camera = zxc_camera_create(post);
  uint8_t* first = zxc_alloc(large);
  CHECK(first != NULL);
  memset(first, 1, large);
  zxc_free(first);
  // The same, or a little smaller.
  uint8_t* again = zxc_alloc(large - 1000);
  CHECK(again == first);
  zxc_free(again);
  // Not for one much smaller, nor larger.
  uint8_t* smaller = zxc_alloc(large / 2);
  CHECK(smaller != first);
  uint8_t* larger = zxc_alloc(large + 1);
  CHECK(larger != first);
  zxc_free(smaller);
  zxc_free(larger);
  // Small blocks are left to the system.
  uint8_t* small = zxc_alloc(100);
  CHECK(small != NULL);
  zxc_free(small);
  zxc_free(NULL);
  CHECK(zxc_alloc(SIZE_MAX) == NULL);
  zxc_camera_release(camera);
}

// What is freed when the last camera has gone is not kept. The last test: the
// sanitizer of leaks tells.
static void keeps_no_blocks_without_a_camera(void) {
  uint8_t* block = zxc_alloc(1024 * 1024);
  CHECK(block != NULL);
  zxc_free(block);
}

int main(void) {
  zxc_cond_init(&dart_wake);
  keeps_large_blocks();
  processes_a_frame_without_a_copy();
  replaces_the_waiting_frame();
  keeps_buffers_for_the_camera();
  keeps_the_rate();
  survives_wrong_times();
  does_not_make_up_for_a_stall();
  keeps_the_rate_when_it_is_set_again();
  keeps_the_results_of_eight_frames();
  reports_errors();
  delivers_messages_in_order();
  delivers_messages_before_it_ends();
  gives_no_result_when_off();
  refuses_what_it_cannot_run();
  takes_larger_processors();
  is_given_something_to_do_once();
  takes_processors_without_messages();
  hands_frames_to_isolates();
  outlives_what_it_serves();
  waits_for_isolates_that_start_late();
  can_be_asked_when_disposed_of();
  takes_frames_of_one_session();
  pauses();
  tells_the_frame_rate();
  copies_frames();
  refuses_frames_that_are_not_sound();
  submits_copies();
  makes_images_one_at_a_time();
  keeps_no_blocks_without_a_camera();
  return finish();
}
