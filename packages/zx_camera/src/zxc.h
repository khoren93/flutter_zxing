/*
 * The core of zx_camera, between the camera of a platform and the frame tasks
 * of an app.
 *
 * Internal: for the Dart side of the plugin (lib/src/ffi/bindings.g.dart is
 * generated from it) and for its platform sides. Native processors only need
 * include/zxc_processor.h.
 *
 *   zxc_session    a platform's camera while it is open: submits frames
 *   zxc_camera     a ZxCamera: hands each frame to its tasks
 *   zxc_task       a frame task: a native processor on a thread of its own, or
 *                  an isolate that takes frames when it is ready
 *
 * A frame is never copied on the way. A task has room for one frame besides the
 * one it works on, and a new frame takes the place of the one waiting, so no
 * task slows down the camera or another task. The buffer of a frame goes back
 * to the platform when the last task is done with it.
 *
 * Dart is told by an empty message to a port that there is something to fetch,
 * and fetches it with a call. The messages come from the threads of the core
 * and from zxc_session_submit, never from another function.
 *
 * Functions marked "leaf" are short and call nobody back. Functions marked
 * "finalizer" may be called by a NativeFinalizer.
 */
#ifndef ZXC_H
#define ZXC_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "zxc_processor.h"

#ifdef _WIN32
#define ZXC_EXPORT __declspec(dllexport)
#else
#define ZXC_EXPORT __attribute__((visibility("default")))
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef struct zxc_camera zxc_camera;
typedef struct zxc_session zxc_session;
typedef struct zxc_task zxc_task;

/* Dart_PostCObject: NativeApi.postCObject of dart:ffi. */
typedef bool (*zxc_post)(int64_t port, void* message);

/* The time on the clock of zxc_frame.time_ns. Leaf. */
ZXC_EXPORT int64_t zxc_now(void);

/* Frees what the core handed over to Dart. Leaf. */
ZXC_EXPORT void zxc_free(void* memory);

/* Cameras, for Dart. */

typedef struct zxc_camera_stats {
  uint64_t delivered; /* Frames submitted. */
  uint64_t lost;      /* Frames for which there was no buffer to spare. */
  double frame_rate;  /* Per second, over the last second. */
  int32_t held;       /* Frames that tasks hold now. */
  int32_t reserved;
} zxc_camera_stats;

/* NULL if out of memory. */
ZXC_EXPORT zxc_camera* zxc_camera_create(zxc_post post);

/* Cancels the tasks and takes no frames any more. */
ZXC_EXPORT void zxc_camera_dispose(zxc_camera* camera);

/* Disposes of the camera, and lets go of it. Finalizer. */
ZXC_EXPORT void zxc_camera_release(zxc_camera* camera);

/* Leaf. */
ZXC_EXPORT void zxc_camera_get_stats(zxc_camera* camera, zxc_camera_stats* out);

/*
 * Sessions. Dart creates one and passes it to the platform, which owns it from
 * then on: starts it and stops it, as often as it likes, and ends it once.
 */

enum {
  /* The most buffers a session can be given. */
  ZXC_MAX_FRAMES = 16
};

/* NULL if out of memory. */
ZXC_EXPORT zxc_session* zxc_session_create(zxc_camera* camera);

/* Takes frames from here on; a session of the camera that did before stops.
 * Tasks together hold no more than `max_frames` of them, 1 to ZXC_MAX_FRAMES:
 * as many as the platform can do without. */
ZXC_EXPORT void zxc_session_start(zxc_session* session, int32_t max_frames);

/* Takes no frames from here on, and drops those waiting. A task in work keeps
 * its frame until it is done. */
ZXC_EXPORT void zxc_session_stop(zxc_session* session);

/* Stops, and lets go of the session: the last call with it, not while another
 * one runs. The place for it is the queue that frames are submitted on. */
ZXC_EXPORT void zxc_session_end(zxc_session* session);

/*
 * Hands a frame to the tasks that want it. struct_size and sequence are set
 * here; a time_ns of 0 means now. Rows go from top to bottom, strides are
 * positive. False if the camera has been disposed of, also by a hot restart or
 * the end of its isolate: close the camera of the platform, and end the
 * session.
 *
 * `release` is called with `buffer` once, always: here if no task takes the
 * frame, otherwise by whoever is the last to need it, on any thread, be it one
 * of Dart, in any call of the core but the leaf ones, and maybe after the end
 * of the session. Until then the planes must stay readable. It may call the
 * core. A lock that it takes must not be held while calling the core.
 */
ZXC_EXPORT bool zxc_session_submit(zxc_session* session, const zxc_frame* frame,
                                   void (*release)(void* buffer), void* buffer);

/* Submits a copy of the frame. Without memory for it, the frame is lost. */
ZXC_EXPORT bool zxc_session_submit_copy(zxc_session* session,
                                        const zxc_frame* frame);

/* Whether the camera has been disposed of, which zxc_session_submit tells by
 * returning false: for a platform that submits nothing while no task wants
 * frames. Leaf. */
ZXC_EXPORT bool zxc_session_is_disposed(zxc_session* session);

/* What a platform's own submit of a frame did. */
enum {
  ZXC_SUBMIT_OK = 0,
  ZXC_SUBMIT_DISPOSED = 1, /* zxc_session_submit returned false. */
  ZXC_SUBMIT_REFUSED = 2   /* The buffer is not one of a frame. */
};

/* What the plugin calls where it cannot link the core: Apple platforms. Only
 * ever pointers, so that it can read them without this header. */
typedef struct zxc_platform {
  void (*start)(zxc_session* session, int32_t max_frames);
  void (*stop)(zxc_session* session);
  void (*end)(zxc_session* session);
  /* Submits a CVPixelBuffer, which it retains. Returns ZXC_SUBMIT_... */
  int32_t (*submit)(zxc_session* session, void* buffer, int64_t time_ns,
                    int32_t rotation, int32_t mirrored);
  bool (*is_disposed)(zxc_session* session);
} zxc_platform;

/* NULL where the plugin links the core. Leaf. */
ZXC_EXPORT const zxc_platform* zxc_platform_functions(void);

/* Tasks, for the isolate of the app. */

enum {
  ZXC_OK = 0,
  ZXC_ERROR_NULL = 1,    /* No processor. */
  ZXC_ERROR_IN_USE = 2,  /* The processor is that of a running task, or the task
                            has been given something to do before. */
  ZXC_ERROR_ABI = 3,     /* Made for another version of zxc_processor.h. */
  ZXC_ERROR_INVALID = 4, /* Functions are missing. */
  ZXC_ERROR_ENDED = 5,   /* The task was cancelled. */
  ZXC_ERROR_SYSTEM = 6   /* Out of memory or threads. */
};

typedef struct zxc_task_stats {
  uint64_t processed;
  uint64_t skipped;
  uint64_t failed;
  uint64_t results_lost;
  int64_t processing_ns; /* Average over the last second, 0 if none. */
  int64_t latency_ns;    /* The same, from capture to end of processing. */
} zxc_task_stats;

/*
 * A task that does nothing yet: either zxc_task_run or zxc_task_run_images
 * gives it a processor, or zxc_task_expect_isolate an isolate, once. `port`
 * gets an empty message when there is something to take with
 * zxc_task_take_result. NULL if out of memory.
 */
ZXC_EXPORT zxc_task* zxc_task_create(zxc_camera* camera, int64_t port);

/* Cancels the task and lets go of it. Finalizer. */
ZXC_EXPORT void zxc_task_release(zxc_task* task);

/* Runs a processor on a thread of its own. Takes it over, and destroys it here
 * on an error, except on ZXC_ERROR_IN_USE. */
ZXC_EXPORT int32_t zxc_task_run(zxc_task* task, zxc_processor* processor);

/* Ends the task when the frame in work is finished and the messages sent before
 * are delivered. */
ZXC_EXPORT void zxc_task_cancel(zxc_task* task);

/*
 * Turns the task off or on; it is on at first. Returns the number of the first
 * frame that counts: results of earlier ones are not wanted any more. The core
 * drops those of processors, the caller those of isolates.
 */
ZXC_EXPORT uint64_t zxc_task_set_enabled(zxc_task* task, bool enabled);

/* The most frames per second; 0 for all. Leaf. */
ZXC_EXPORT void zxc_task_set_max_rate(zxc_task* task, double rate);

/* Copies a message for the processor. False if it takes none, the task has
 * ended, or out of memory. Leaf. */
ZXC_EXPORT bool zxc_task_send(zxc_task* task, const void* data, size_t size);

/* Leaf. */
ZXC_EXPORT void zxc_task_get_stats(zxc_task* task, zxc_task_stats* out);

/* What zxc_task_take_result took. */
enum {
  ZXC_TOOK_NOTHING = 0, /* The next message tells when there is more. */
  ZXC_TOOK_RESULT = 1,
  ZXC_TOOK_ERROR = 2, /* `data` is a message in UTF-8, without a 0. */
  /* The task has ended. Nothing comes any more. A message tells so only if it
   * was the task of a processor: the end of an isolate is for Dart to see. */
  ZXC_TOOK_END = 3
};

/* A result of a task, or an image. */
typedef struct zxc_result {
  uint8_t* data; /* Now the caller's, to zxc_free. NULL if empty. */
  int64_t size;
  int64_t time_ns; /* Of the frame, like all of these. */
  uint64_t sequence;
  int32_t frame_width;
  int32_t frame_height;
  int32_t rotation;
  int32_t mirrored;
  /* The part of the frame an image shows. */
  int32_t crop_x;
  int32_t crop_y;
  int32_t crop_width;
  int32_t crop_height;
  /* Of an image. */
  int32_t format;
  int32_t width;
  int32_t height;
  int32_t row_stride; /* Of the first plane. */
  int32_t color_matrix;
  int32_t full_range;
} zxc_result;

/* Leaf, but for the thread it may wake. */
ZXC_EXPORT int32_t zxc_task_take_result(zxc_task* task, zxc_result* out);

/*
 * Tasks, for an isolate that processes frames. The isolate of the app expects
 * it, then starts it with the address of the task. The one started lets go of
 * the task with zxc_task_detach, as a finalizer too, which it sets up before it
 * attaches; the one of the app does when the other has ended, or did not start,
 * for it may have ended before it set up anything. It is for Dart to tell the
 * isolate that the task was cancelled, or that the app is gone.
 */

/* Keeps the task for an isolate that is to start, until zxc_task_detach.
 * Leaf. */
ZXC_EXPORT void zxc_task_expect_isolate(zxc_task* task);

/* Makes the calling isolate the one that processes the frames of the task.
 * `port` gets an empty message when there is a frame to take. False if the task
 * was cancelled. Leaf. */
ZXC_EXPORT bool zxc_task_attach(zxc_task* task, int64_t port);

/* The waiting frame, valid until zxc_task_finish_frame or zxc_task_detach; NULL
 * if there is none. Leaf. */
ZXC_EXPORT const zxc_frame* zxc_task_take_frame(zxc_task* task);

/* A result of the frames was dropped, for zxc_task_stats.results_lost. Leaf. */
ZXC_EXPORT void zxc_task_add_lost(zxc_task* task);

/* Done with the frame. True if the next one waits: no message comes for it, the
 * isolate takes it when it has handled its other messages. */
ZXC_EXPORT bool zxc_task_finish_frame(zxc_task* task, bool failed);

/* The isolate processes no more frames: the task has ended. Lets go of it.
 * Finalizer, which takes the frame in work from an isolate that was killed.
 * Does nothing the second time: only for a caller that keeps the task itself,
 * as the isolate of the app does. */
ZXC_EXPORT void zxc_task_detach(zxc_task* task);

/* Images. */

enum {
  /* 3 bytes per pixel. Only images come in it. */
  ZXC_FORMAT_RGB = 1000,
  ZXC_MAX_IMAGE_SIDE = 16384
};

typedef struct zxc_image_options {
  int32_t format; /* Any but ZXC_FORMAT_YUV420. */
  int32_t width;  /* 0: as the height tells. Both 0: not scaled. */
  int32_t height;
  int32_t upright; /* 1: turned by the rotation of the frame. */
  /* The part of the picture, in fractions. */
  double left;
  double top;
  double right;
  double bottom;
} zxc_image_options;

/* Runs the conversion of frames to images: results with the image fields set.
 * The next image is made when the last one has been taken and
 * zxc_task_take_result has found nothing more: of the last frame then. Nothing
 * is made for an owner that does not come for it. */
ZXC_EXPORT int32_t zxc_task_run_images(zxc_task* task,
                                       const zxc_image_options* options);

/* The memory a conversion needs, to use again for the next one. */
typedef struct zxc_converter zxc_converter;

/* NULL if out of memory. */
ZXC_EXPORT zxc_converter* zxc_converter_create(void);

/* Finalizer. */
ZXC_EXPORT void zxc_converter_free(zxc_converter* converter);

/*
 * Converts all of a frame, whatever part of the picture the options say. Sets
 * the fields of an image in `out`, not those that tell where it is in the whole
 * frame. YUV keeps its range and matrix; that of RGB has the full range. False
 * if out of memory, the frame is not one of its format, there is no such image,
 * or the image would have a side of more than ZXC_MAX_IMAGE_SIDE.
 */
ZXC_EXPORT bool zxc_convert(zxc_converter* converter, const zxc_frame* frame,
                            const zxc_image_options* options, zxc_result* out);

/* zxc_frame_crop, for Dart. Leaf. */
ZXC_EXPORT bool zxc_crop(const zxc_frame* frame, int32_t x, int32_t y,
                         int32_t width, int32_t height, zxc_frame* out);

/* A copy of a frame and its pixels in one block, to zxc_free. The planes keep
 * their strides, and interleaved ones stay interleaved. NULL if out of memory
 * or the frame is not one of its format. */
ZXC_EXPORT zxc_frame* zxc_frame_copy(const zxc_frame* frame);

#ifdef __cplusplus
}
#endif

#endif /* ZXC_H */
