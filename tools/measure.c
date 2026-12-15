// Run a program and write what it took to a file, as JSON.
//
//     measure RESULT PROGRAM [ARGUMENT...]
//
// wall_ns       elapsed time, from the program's exec to its exit: a shell
//               from its own start, not from the last command it becomes
// cpu_ns        user and system time, of the program and the children it
//               waited for, and each apart as user_ns and system_ns
// minor_faults, major_faults
//               page faults, as the same rusage counts them: minor ones
//               map a page already in memory, or a new zeroed one; major
//               ones wait for the disk
// instructions, cycles, branch_misses
//               counted in user space, the program's threads and children
//               among them, as one group, so all three cover the same span
// l1d_misses, llc_misses
//               level-1 data cache read misses and last-level cache misses,
//               counted likewise as a second group
//
// A group is null where the kernel will not count it, or could not count it
// the whole time: there are only so many counters, and another program,
// such as one watching the machine, may hold some. The first group is
// pinned, so the second never takes its counters.
//
// rss_bytes     the program's own peak resident memory, its children's not
// cgroup_bytes  the peak of the cgroup this runs in, or null: what a whole
//               tree of processes held, when it is alone in a new cgroup
//
// The peak is read from the program as it exits, rather than from `wait4`,
// whose answer is never less than the peak of whatever forked it.
#define _GNU_SOURCE
#include <errno.h>
#include <linux/perf_event.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ptrace.h>
#include <sys/resource.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static long long peak_resident(pid_t program) {
    char path[64], line[256];
    long long kilobytes = -1;
    snprintf(path, sizeof path, "/proc/%d/status", program);
    FILE *file = fopen(path, "r");
    if (!file) return -1;
    while (fgets(line, sizeof line, file))
        if (sscanf(line, "VmHWM: %lld kB", &kilobytes) == 1) break;
    fclose(file);
    return kilobytes < 0 ? -1 : kilobytes * 1024;
}

static long long peak_cgroup(void) {
    char line[4096], path[4200];
    long long bytes = -1;
    FILE *file = fopen("/proc/self/cgroup", "r");
    if (!file) return -1;
    path[0] = 0;
    while (fgets(line, sizeof line, file)) {
        line[strcspn(line, "\n")] = 0;
        if (!strncmp(line, "0::", 3))
            snprintf(path, sizeof path, "/sys/fs/cgroup%s/memory.peak", line + 3);
    }
    fclose(file);
    if (!path[0] || !(file = fopen(path, "r"))) return -1;
    if (fscanf(file, "%lld", &bytes) != 1) bytes = -1;
    fclose(file);
    return bytes;
}

static void field(FILE *file, const char *name, long long value, const char *end) {
    if (value < 0) fprintf(file, "\"%s\": null%s", name, end);
    else fprintf(file, "\"%s\": %lld%s", name, value, end);
}

static long long nanoseconds(struct timeval time) {
    return time.tv_sec * 1000000000LL + time.tv_usec * 1000LL;
}

#define CACHE(cache, result)                                                                 \
    (PERF_COUNT_HW_CACHE_##cache | PERF_COUNT_HW_CACHE_OP_READ << 8 |                       \
     PERF_COUNT_HW_CACHE_RESULT_##result << 16)

struct event {
    const char *name;
    unsigned type;
    unsigned long long config;
};

// Counted on the program from its exec, in user space only, as
// perf_event_paranoid 2 allows, each group with the first event leading.
static const struct event CORE[] = {
    {"instructions", PERF_TYPE_HARDWARE, PERF_COUNT_HW_INSTRUCTIONS},
    {"cycles", PERF_TYPE_HARDWARE, PERF_COUNT_HW_CPU_CYCLES},
    {"branch_misses", PERF_TYPE_HARDWARE, PERF_COUNT_HW_BRANCH_MISSES},
};
static const struct event MEMORY[] = {
    {"l1d_misses", PERF_TYPE_HW_CACHE, CACHE(L1D, MISS)},
    {"llc_misses", PERF_TYPE_HARDWARE, PERF_COUNT_HW_CACHE_MISSES},
};
#define COUNT(events) (int)(sizeof events / sizeof *events)

// Open `events` as a group on `program`, returning its leader, or -1 when
// any of them cannot be counted.
static int open_group(const struct event *events, int count, pid_t program, int pinned) {
    int leader = -1;
    for (int i = 0; i < count; i++) {
        struct perf_event_attr counted = {
            .type = events[i].type,
            .size = sizeof counted,
            .config = events[i].config,
            .read_format = PERF_FORMAT_GROUP | PERF_FORMAT_TOTAL_TIME_ENABLED |
                           PERF_FORMAT_TOTAL_TIME_RUNNING,
            .disabled = i == 0,
            .enable_on_exec = i == 0,
            .pinned = pinned && i == 0,
            .exclude_kernel = 1,
            .exclude_hv = 1,
            .inherit = 1,
        };
        int fd = syscall(SYS_perf_event_open, &counted, program, -1, leader, 0);
        if (fd < 0) {
            if (leader >= 0) close(leader);
            return -1;
        }
        if (i == 0) leader = fd;
    }
    return leader;
}

// A group's counts into `values`, or -1 for each where it could not be read
// or was not counted for the whole time it was enabled.
static void read_group(int leader, int count, long long *values) {
    uint64_t found[3 + 8];
    int whole = leader >= 0 && read(leader, found, sizeof found) == (ssize_t)((3 + count) * 8) &&
                found[0] == (uint64_t)count && found[1] > 0 && found[1] == found[2];
    for (int i = 0; i < count; i++) values[i] = whole ? (long long)found[3 + i] : -1;
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: measure RESULT PROGRAM [ARGUMENT...]\n");
        return 2;
    }
    pid_t child = fork();
    if (child < 0) return 1;
    if (child == 0) {
        // Stop until the parent has attached its counter.
        if (ptrace(PTRACE_TRACEME, 0, 0, 0) || raise(SIGSTOP)) _exit(126);
        execvp(argv[2], argv + 2);
        perror(argv[2]);
        _exit(127);
    }
    int status;
    if (waitpid(child, &status, 0) < 0 || !WIFSTOPPED(status)) return 1;
    long options = PTRACE_O_TRACEEXEC | PTRACE_O_TRACEEXIT | PTRACE_O_EXITKILL;
    if (ptrace(PTRACE_SETOPTIONS, child, 0, options)) return 1;
    int core = open_group(CORE, COUNT(CORE), child, 1);
    int memory = open_group(MEMORY, COUNT(MEMORY), child, 0);

    struct timespec start, end;
    struct rusage usage;
    long long resident = -1;
    int execs = 0;
    clock_gettime(CLOCK_MONOTONIC, &start);
    if (ptrace(PTRACE_CONT, child, 0, 0)) return 1;
    for (;;) {
        if (wait4(child, &status, 0, &usage) < 0) {
            if (errno == EINTR) continue;
            return 1;
        }
        if (!WIFSTOPPED(status)) break;
        int event = status >> 16;
        // The program's own exec starts the clock, and a later one, as of a
        // shell becoming its last command, leaves it be.
        if (event == PTRACE_EVENT_EXEC && !execs++) clock_gettime(CLOCK_MONOTONIC, &start);
        if (event == PTRACE_EVENT_EXIT) resident = peak_resident(child);
        // Anything but those two is a signal on its way to the program.
        if (ptrace(PTRACE_CONT, child, 0, event ? 0 : WSTOPSIG(status)) && errno != ESRCH)
            return 1;
    }
    clock_gettime(CLOCK_MONOTONIC, &end);
    if (WIFSIGNALED(status)) {
        fprintf(stderr, "%s: signal %d\n", argv[2], WTERMSIG(status));
        return 128 + WTERMSIG(status);
    }
    if (WEXITSTATUS(status)) return WEXITSTATUS(status);

    long long counts[COUNT(CORE) + COUNT(MEMORY)];
    read_group(core, COUNT(CORE), counts);
    read_group(memory, COUNT(MEMORY), counts + COUNT(CORE));
    FILE *result = fopen(argv[1], "w");
    if (!result) return 1;
    fputc('{', result);
    field(result, "wall_ns",
          (end.tv_sec - start.tv_sec) * 1000000000LL + end.tv_nsec - start.tv_nsec, ", ");
    long long user = nanoseconds(usage.ru_utime), system = nanoseconds(usage.ru_stime);
    field(result, "cpu_ns", user + system, ", ");
    field(result, "user_ns", user, ", ");
    field(result, "system_ns", system, ", ");
    field(result, "minor_faults", usage.ru_minflt, ", ");
    field(result, "major_faults", usage.ru_majflt, ", ");
    for (int i = 0; i < COUNT(CORE); i++) field(result, CORE[i].name, counts[i], ", ");
    for (int i = 0; i < COUNT(MEMORY); i++)
        field(result, MEMORY[i].name, counts[COUNT(CORE) + i], ", ");
    field(result, "rss_bytes", resident, ", ");
    field(result, "cgroup_bytes", peak_cgroup(), "}\n");
    return fclose(result) == 0 ? 0 : 1;
}
