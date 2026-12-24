/* Test harness only (LD_PRELOAD): pins std::random_device and the wall clock. First: replaces std::random_device::_M_getval() by a deterministic splitmix64 stream, seed = env FIXED_RD_SEED.
 * Lets the UNMODIFIED Structural MAT binary (whose samplers seed std::mt19937 from std::random_device) run reproducibly.
 * No method source is touched; without the preload the program behaves as before. */
#include <stdint.h>
#include <stdlib.h>
static uint64_t st; static int init;
unsigned int _ZNSt13random_device9_M_getvalEv(void *self) {
    (void)self;
    if (!init) { const char *e = getenv("FIXED_RD_SEED"); st = e ? strtoull(e, 0, 10) : 12345ULL; init = 1; }
    uint64_t z = (st += 0x9E3779B97F4A7C15ULL);
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL; z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL; z ^= z >> 31;
    return (unsigned int)z;
}

/* CGAL::Random (random "pseudo-infinite" points of the Delaunay insertion in spaceVoronoi) takes its default seed from the wall clock:
 * pin the wall clock too. Monotonic clocks (timers printed by the program) are left alone. */
#define _GNU_SOURCE
#include <time.h>
#include <sys/time.h>
#include <sys/syscall.h>
#include <unistd.h>
#define FIXED_SEC 1700000000L
time_t time(time_t *t) { if (t) *t = FIXED_SEC; return FIXED_SEC; }
int gettimeofday(struct timeval *restrict tv, struct timezone *restrict tz) { (void)tz; if (tv) { tv->tv_sec = FIXED_SEC; tv->tv_usec = 0; } return 0; }
int clock_gettime(clockid_t c, struct timespec *ts) {
    if (c == CLOCK_REALTIME || c == CLOCK_REALTIME_COARSE) { ts->tv_sec = FIXED_SEC; ts->tv_nsec = 0; return 0; }
    return (int)syscall(SYS_clock_gettime, c, ts);
}
