#include <stdint.h>
#include <time.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/file.h>
#include <stdio.h>

uint64_t pulse_now(void) { return clock_gettime_nsec_np(CLOCK_REALTIME) / 1000000; }
void pulse_wait(void) { usleep(200000); }
int32_t pulse_lock(const char *path) {
    int fd = open(path, O_CREAT | O_RDWR | O_CLOEXEC, 0600);
    if (fd >= 0 && flock(fd, LOCK_EX) != 0) { close(fd); return -1; }
    return fd;
}
void pulse_unlock(int32_t fd) { close(fd); }
int32_t pulse_commit(const char *tmp, const char *path) { return rename(tmp, path); }
int32_t pulse_terminal(void) { return isatty(STDOUT_FILENO); }
