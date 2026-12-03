#if !defined(_WIN32) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE /* pthread_setname_np */
#endif

#include "zxc_os.h"

#include <stdlib.h>

#include "zxc.h"

#if defined(_WIN32)
#include <process.h>
#elif defined(__APPLE__)
#include <pthread/qos.h>
#include <time.h>
#else
#include <sys/resource.h>
#include <time.h>
#endif

int64_t zxc_now(void) {
#if defined(_WIN32)
  LARGE_INTEGER frequency, count;
  QueryPerformanceFrequency(&frequency);
  QueryPerformanceCounter(&count);
  return count.QuadPart / frequency.QuadPart * 1000000000 +
         count.QuadPart % frequency.QuadPart * 1000000000 / frequency.QuadPart;
#elif defined(__APPLE__)
  return (int64_t)clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
#else
  struct timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return (int64_t)now.tv_sec * 1000000000 + now.tv_nsec;
#endif
}

enum { STACK_SIZE = 2 * 1024 * 1024 };

typedef struct start {
  void (*run)(void* argument);
  void* argument;
} start;

#ifdef _WIN32

static unsigned __stdcall begin(void* argument) {
  const start s = *(const start*)argument;
  free(argument);
  SetThreadDescription(GetCurrentThread(), L"zx_camera");
  s.run(s.argument);
  return 0;
}

static bool create(start* s) {
  const uintptr_t thread = _beginthreadex(
      NULL, STACK_SIZE, begin, s, STACK_SIZE_PARAM_IS_A_RESERVATION, NULL);
  if (thread == 0) return false;
  CloseHandle((HANDLE)thread);
  return true;
}

#else

static void* begin(void* argument) {
  const start s = *(const start*)argument;
  free(argument);
#if defined(__APPLE__)
  pthread_setname_np("zx_camera");
#else
  pthread_setname_np(pthread_self(), "zx_camera");
  /* A thread starts with the priority of the one that made it: the user
   * interface's, here. */
  setpriority(PRIO_PROCESS, 0, 0);
#endif
  s.run(s.argument);
  return NULL;
}

static bool create(start* s) {
  pthread_attr_t attributes;
  pthread_t thread;
  bool created;
  if (pthread_attr_init(&attributes) != 0) return false;
  pthread_attr_setdetachstate(&attributes, PTHREAD_CREATE_DETACHED);
  pthread_attr_setstacksize(&attributes, STACK_SIZE);
#ifdef __APPLE__
  pthread_attr_set_qos_class_np(&attributes, QOS_CLASS_USER_INITIATED, 0);
#endif
  created = pthread_create(&thread, &attributes, begin, s) == 0;
  pthread_attr_destroy(&attributes);
  return created;
}

#endif

bool zxc_thread_start(void (*run)(void* argument), void* argument) {
  start* s = malloc(sizeof *s);
  if (s == NULL) return false;
  s->run = run;
  s->argument = argument;
  if (create(s)) return true;
  free(s);
  return false;
}
