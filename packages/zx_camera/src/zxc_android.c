/* Frames of Android: the native methods of Core.kt. */
#include <jni.h>
#include <stdlib.h>

#include "zxc.h"
#include "zxc_os.h"

static JavaVM* vm;
static jmethodID close_method; /* Of AutoCloseable. */

/* An image that a frame is in. */
typedef struct image {
  jobject object;
  struct image* next;
} image;

/* Images to close, by a thread of their own: whoever is the last to need one
 * may be a thread that Java does not know. */
static zxc_mutex lock = ZXC_MUTEX_INIT;
static zxc_cond wake = PTHREAD_COND_INITIALIZER;
static image* first;
static bool has_closer;

static void close_image(JNIEnv* env, image* i) {
  (*env)->CallVoidMethod(env, i->object, close_method);
  if ((*env)->ExceptionCheck(env)) (*env)->ExceptionClear(env);
  (*env)->DeleteGlobalRef(env, i->object);
  free(i);
}

static void close_images(void* argument) {
  JavaVMAttachArgs arguments = {JNI_VERSION_1_6, "zx_camera", NULL};
  JNIEnv* env;
  (void)argument;
  if ((*vm)->AttachCurrentThreadAsDaemon(vm, &env, &arguments) != JNI_OK) {
    zxc_mutex_lock(&lock);
    has_closer = false;
    zxc_mutex_unlock(&lock);
    return;
  }
  for (;;) {
    image* i;
    zxc_mutex_lock(&lock);
    while (first == NULL) zxc_cond_wait(&wake, &lock);
    i = first;
    first = i->next;
    zxc_mutex_unlock(&lock);
    close_image(env, i);
  }
}

static void release_image(void* buffer) {
  image* i = buffer;
  JNIEnv* env;
  if ((*vm)->GetEnv(vm, (void**)&env, JNI_VERSION_1_6) == JNI_OK &&
      !(*env)->ExceptionCheck(env)) {
    close_image(env, i);
    return;
  }
  zxc_mutex_lock(&lock);
  i->next = first;
  first = i;
  if (!has_closer) has_closer = zxc_thread_start(close_images, NULL);
  zxc_cond_signal(&wake);
  zxc_mutex_unlock(&lock);
}

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* java, void* reserved);
JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* java, void* reserved) {
  JNIEnv* env;
  jclass closeable;
  (void)reserved;
  vm = java;
  if ((*vm)->GetEnv(vm, (void**)&env, JNI_VERSION_1_6) != JNI_OK) {
    return JNI_ERR;
  }
  closeable = (*env)->FindClass(env, "java/lang/AutoCloseable");
  if (closeable == NULL) return JNI_ERR;
  close_method = (*env)->GetMethodID(env, closeable, "close", "()V");
  (*env)->DeleteLocalRef(env, closeable);
  return close_method == NULL ? JNI_ERR : JNI_VERSION_1_6;
}

#define NATIVE(type, name) \
  JNIEXPORT type JNICALL Java_com_markosyan_zx_1camera_Core_##name

NATIVE(void, start)(JNIEnv*, jclass, jlong, jint);
NATIVE(void, start)
(JNIEnv* env, jclass class, jlong session, jint max_frames) {
  (void)env, (void)class;
  zxc_session_start((zxc_session*)(intptr_t)session, max_frames);
}

NATIVE(void, stop)(JNIEnv*, jclass, jlong);
NATIVE(void, stop)(JNIEnv* env, jclass class, jlong session) {
  (void)env, (void)class;
  zxc_session_stop((zxc_session*)(intptr_t)session);
}

NATIVE(void, end)(JNIEnv*, jclass, jlong);
NATIVE(void, end)(JNIEnv* env, jclass class, jlong session) {
  (void)env, (void)class;
  zxc_session_end((zxc_session*)(intptr_t)session);
}

static bool describe(JNIEnv* env, jobject const buffers[3],
                     const jint row_strides[3], const jint pixel_strides[3],
                     zxc_frame* frame) {
  const zxc_plane* u = &frame->planes[1];
  const zxc_plane* v = &frame->planes[2];
  int32_t i;
  for (i = 0; i < 3; i++) {
    const int32_t half = i == 0 ? 1 : 2;
    zxc_plane* plane = &frame->planes[i];
    int64_t last;
    plane->data = (*env)->GetDirectBufferAddress(env, buffers[i]);
    plane->width = (frame->width + half - 1) / half;
    plane->height = (frame->height + half - 1) / half;
    plane->row_stride = row_strides[i];
    plane->pixel_stride = pixel_strides[i];
    last = (int64_t)(plane->height - 1) * plane->row_stride +
           (int64_t)(plane->width - 1) * plane->pixel_stride;
    if (plane->data == NULL ||
        (*env)->GetDirectBufferCapacity(env, buffers[i]) <= last) {
      return false;
    }
  }
  frame->plane_count = 3;
  frame->format = ZXC_FORMAT_YUV420;
  if (frame->planes[0].pixel_stride == 1 && u->row_stride == v->row_stride &&
      u->pixel_stride == v->pixel_stride) {
    if (u->pixel_stride == 1) {
      frame->format = ZXC_FORMAT_I420;
    } else if (u->pixel_stride == 2 && v->data == u->data + 1) {
      frame->format = ZXC_FORMAT_NV12;
    } else if (u->pixel_stride == 2 && u->data == v->data + 1) {
      frame->format = ZXC_FORMAT_NV21;
    }
  }
  /* What the cameras of Android deliver in YUV_420_888: that of JPEG. */
  frame->color_matrix = ZXC_MATRIX_BT601;
  frame->full_range = 1;
  return true;
}

NATIVE(jboolean, isDisposed)(JNIEnv*, jclass, jlong);
NATIVE(jboolean, isDisposed)(JNIEnv* env, jclass class, jlong session) {
  (void)env, (void)class;
  return zxc_session_is_disposed((zxc_session*)(intptr_t)session) ? JNI_TRUE
                                                                  : JNI_FALSE;
}

/* Closes `object` when nobody needs it any more. */
NATIVE(jint, submit)
(JNIEnv*, jclass, jlong, jobject, jobject, jobject, jobject, jint, jint, jint,
 jint, jint, jint, jint, jint, jint, jboolean, jlong);
NATIVE(jint, submit)
(JNIEnv* env, jclass class, jlong session, jobject object, jobject y, jobject u,
 jobject v, jint y_row, jint u_row, jint v_row, jint y_pixel, jint u_pixel,
 jint v_pixel, jint width, jint height, jint rotation, jboolean mirrored,
 jlong time_ns) {
  const jobject buffers[3] = {y, u, v};
  const jint row_strides[3] = {y_row, u_row, v_row};
  const jint pixel_strides[3] = {y_pixel, u_pixel, v_pixel};
  zxc_frame frame = {0};
  image* i = malloc(sizeof *i);
  (void)class;
  frame.width = width;
  frame.height = height;
  frame.rotation = rotation;
  frame.mirrored = mirrored == JNI_TRUE;
  frame.time_ns = time_ns;
  if (i != NULL) i->object = (*env)->NewGlobalRef(env, object);
  if (i == NULL || i->object == NULL ||
      !describe(env, buffers, row_strides, pixel_strides, &frame)) {
    if (i != NULL && i->object != NULL) (*env)->DeleteGlobalRef(env, i->object);
    free(i);
    (*env)->CallVoidMethod(env, object, close_method);
    return ZXC_SUBMIT_REFUSED;
  }
  return zxc_session_submit((zxc_session*)(intptr_t)session, &frame,
                            release_image, i)
             ? ZXC_SUBMIT_OK
             : ZXC_SUBMIT_DISPOSED;
}
