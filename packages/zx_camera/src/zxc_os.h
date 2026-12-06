/* What the core needs of the operating system. */
#ifndef ZXC_OS_H
#define ZXC_OS_H

#include <stdbool.h>
#include <stdint.h>

#ifdef _WIN32

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef SRWLOCK zxc_mutex;
typedef CONDITION_VARIABLE zxc_cond;
#define ZXC_MUTEX_INIT SRWLOCK_INIT

static inline void zxc_mutex_init(zxc_mutex* m) { InitializeSRWLock(m); }
static inline void zxc_mutex_destroy(zxc_mutex* m) { (void)m; }
static inline void zxc_mutex_lock(zxc_mutex* m) { AcquireSRWLockExclusive(m); }
static inline void zxc_mutex_unlock(zxc_mutex* m) {
  ReleaseSRWLockExclusive(m);
}
static inline void zxc_cond_init(zxc_cond* c) {
  InitializeConditionVariable(c);
}
static inline void zxc_cond_destroy(zxc_cond* c) { (void)c; }
static inline void zxc_cond_signal(zxc_cond* c) { WakeConditionVariable(c); }
static inline void zxc_cond_wait(zxc_cond* c, zxc_mutex* m) {
  SleepConditionVariableSRW(c, m, INFINITE, 0);
}

typedef volatile LONG zxc_count;
static inline void zxc_count_up(zxc_count* c) { InterlockedIncrement(c); }
static inline bool zxc_count_down(zxc_count* c) {
  return InterlockedDecrement(c) == 0;
}
static inline bool zxc_count_is_zero(zxc_count* c) {
  return InterlockedCompareExchange(c, 0, 0) == 0;
}

/* A place for one pointer, which threads take and put without locks. */
typedef void* volatile zxc_slot;
static inline void* zxc_slot_take(zxc_slot* s) {
  return InterlockedExchangePointer((PVOID volatile*)s, NULL);
}
static inline bool zxc_slot_put(zxc_slot* s, void* p) {
  return InterlockedCompareExchangePointer((PVOID volatile*)s, p, NULL) == NULL;
}

#else

#include <pthread.h>

typedef pthread_mutex_t zxc_mutex;
typedef pthread_cond_t zxc_cond;
#define ZXC_MUTEX_INIT PTHREAD_MUTEX_INITIALIZER

static inline void zxc_mutex_init(zxc_mutex* m) { pthread_mutex_init(m, NULL); }
static inline void zxc_mutex_destroy(zxc_mutex* m) { pthread_mutex_destroy(m); }
static inline void zxc_mutex_lock(zxc_mutex* m) { pthread_mutex_lock(m); }
static inline void zxc_mutex_unlock(zxc_mutex* m) { pthread_mutex_unlock(m); }
static inline void zxc_cond_init(zxc_cond* c) { pthread_cond_init(c, NULL); }
static inline void zxc_cond_destroy(zxc_cond* c) { pthread_cond_destroy(c); }
static inline void zxc_cond_signal(zxc_cond* c) { pthread_cond_signal(c); }
static inline void zxc_cond_wait(zxc_cond* c, zxc_mutex* m) {
  pthread_cond_wait(c, m);
}

typedef int32_t zxc_count;
static inline void zxc_count_up(zxc_count* c) {
  __atomic_add_fetch(c, 1, __ATOMIC_RELAXED);
}
static inline bool zxc_count_down(zxc_count* c) {
  return __atomic_sub_fetch(c, 1, __ATOMIC_ACQ_REL) == 0;
}
static inline bool zxc_count_is_zero(zxc_count* c) {
  return __atomic_load_n(c, __ATOMIC_ACQUIRE) == 0;
}

/* A place for one pointer, which threads take and put without locks. */
typedef void* zxc_slot;
static inline void* zxc_slot_take(zxc_slot* s) {
  return __atomic_exchange_n(s, NULL, __ATOMIC_ACQUIRE);
}
static inline bool zxc_slot_put(zxc_slot* s, void* p) {
  void* expected = NULL;
  return __atomic_compare_exchange_n(s, &expected, p, false, __ATOMIC_RELEASE,
                                     __ATOMIC_RELAXED);
}

#endif

/* Runs a function on a new thread, with a stack of 2 MB and the priority of
 * work the user waits for, below that of the user interface. */
bool zxc_thread_start(void (*run)(void* argument), void* argument);

#endif /* ZXC_OS_H */
