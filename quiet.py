"""Measure only while the rest of the machine is quiet.

Load averages lag by a minute and count the measurement itself, so this reads
how much processor time went to anything else while a sample ran, from two
counters the kernel keeps in nanoseconds: the root cgroup's `usage_usec` for
the whole machine, which is current to a tick, and /proc/schedstat's run time
of each CPU, which adds a task's time when it leaves the CPU. So a sample is
judged over its own span, however short. A sample that was disturbed is thrown
away and taken again once the machine has been quiet for a while."""

import os
import sys
import time
from pathlib import Path

# How many threads' worth of other work a sample can stand, anywhere on the
# machine: a desktop doing nothing much is under one. More than this slows a
# sample through the shared cache, memory and clock speed.
MACHINE_LIMIT = 1.5
# The same on the core a program is pinned to, both its threads together,
# where other work slows it directly.
CORE_LIMIT = 0.05
# What starting a sample and reading its result take on the core, which no
# sample counts as its own, and a tick of the counters besides.
SLACK_SECONDS = 0.01

# A machine is quiet once one short check finds it so; where it does not,
# once it has been quiet for this many windows in a row. A wait is not what
# brings the core's clock up: the warm-up before the samples does.
CHECK_SECONDS = 0.3
WINDOW_SECONDS = 1
QUIET_WINDOWS = 3
# What a sample's fingerprint keeps of this file: the limits that say what
# quiet is, so that a sample is taken again when they change, and not when the
# code that applies them is only rewritten.
LIMITS = {
    "machine": MACHINE_LIMIT,
    "core": CORE_LIMIT,
    "slack": SLACK_SECONDS,
    "check": CHECK_SECONDS,
    "window": WINDOW_SECONDS,
    "windows": QUIET_WINDOWS,
}
# How many samples in a row may find no huge page before a run stops. Waiting
# does not mend memory in small pieces, as it does a busy machine. This is not
# in LIMITS, as it says when to give up and not what a good sample is.
REFUSALS = 3
VMSTAT = Path("/proc/vmstat")
HUGE_PAGES = Path("/sys/kernel/mm/transparent_hugepage/enabled")
MACHINE = Path("/sys/fs/cgroup/cpu.stat")
SCHEDSTAT = Path("/proc/schedstat")


def machine_seconds(stat):
    """The seconds of work on the whole machine in the root cgroup's
    cpu.stat: every process's, the kernel's among them."""
    for line in stat.splitlines():
        name, value = line.split()
        if name == "usage_usec":
            return int(value) / 1e6
    raise ValueError("cpu.stat has no usage_usec")


def busy_seconds(schedstat, cpus=None):
    """The seconds of work in /proc/schedstat's text, on `cpus` or on every
    one: each CPU's eighth field, its tasks' run time in nanoseconds."""
    total = 0
    for line in schedstat.splitlines():
        name, *fields = line.split()
        if name.startswith("cpu") and (cpus is None or int(name[3:]) in cpus):
            total += int(fields[6])
    return total / 1e9


def huge_pages_refused(vmstat=None):
    """How many times since the machine started a program asked for a huge
    page and the kernel had none, by /proc/vmstat's text; none on a kernel
    without them. It stops the program to look for one first, so a program that
    asks runs far slower on a machine whose free memory is in small pieces."""
    if vmstat is None:
        vmstat = VMSTAT.read_text() if VMSTAT.exists() else ""
    for line in vmstat.splitlines():
        name, value = line.split()
        if name == "thp_fault_fallback":
            return int(value)
    return 0


def huge_pages(setting=None):
    """Which programs the kernel gives huge pages to: "always" for every one,
    "madvise" for those that ask, or "never"; None on a kernel without them."""
    if setting is None:
        setting = HUGE_PAGES.read_text() if HUGE_PAGES.exists() else ""
    _, chosen, rest = setting.partition("[")
    return rest.partition("]")[0] if chosen else None


def core_of(cpu):
    """Every thread of `cpu`'s core, itself among them."""
    path = f"/sys/devices/system/cpu/cpu{cpu}/topology/thread_siblings_list"
    threads = set()
    for part in Path(path).read_text().strip().split(","):
        first, _, last = part.partition("-")
        threads |= set(range(int(first), int(last or first) + 1))
    return threads


def last_core():
    """The first thread of the last core. Desktops and interrupts settle on
    the first few cores, so the last is the likeliest to be idle."""
    return max(min(core_of(cpu)) for cpu in os.sched_getaffinity(0))


def disturbed(elapsed, machine, core):
    """Whether others' seconds of work, on the machine and on the core, were
    too many for a sample of `elapsed` seconds."""
    return (
        machine > MACHINE_LIMIT * elapsed + SLACK_SECONDS
        or core > CORE_LIMIT * elapsed + SLACK_SECONDS
    )


class Activity:
    """What the machine does from here on, on `cpu`'s core and altogether."""

    def __init__(self, cpu=None):
        self.core = set() if cpu is None else core_of(cpu)
        self.before = MACHINE.read_text(), SCHEDSTAT.read_text()
        self.start = time.monotonic()

    def others(self, own_seconds=0.0):
        """The threads' worth of work that was not the sample's own, which
        took `own_seconds`, on the machine and on the core, and whether it was
        enough to disturb it."""
        elapsed = time.monotonic() - self.start
        after = MACHINE.read_text(), SCHEDSTAT.read_text()
        return judged(elapsed, self.before, after, self.core, own_seconds)


def judged(elapsed, before, after, core, own_seconds=0.0):
    """What `others` says of `elapsed` seconds between two readings of
    (cpu.stat, /proc/schedstat). Work still running when the span ends is in
    the machine's count but not yet in any CPU's, so it is counted on the
    core too: it may be there."""
    machine = machine_seconds(after[0]) - machine_seconds(before[0])
    seen = busy_seconds(after[1]) - busy_seconds(before[1])
    on_core = busy_seconds(after[1], core) - busy_seconds(before[1], core)
    unseen = max(0.0, machine - seen)
    machine = max(0.0, machine - own_seconds)
    # With no core, as for compiling on every CPU, only the machine counts.
    core = max(0.0, on_core + unseen - own_seconds) if core else 0.0
    return machine / elapsed, core / elapsed, disturbed(elapsed, machine, core)


def can_judge():
    """Whether the kernel keeps the counters quiet is judged by, as a machine
    without version 2 cgroups or with schedstats off does not."""
    return MACHINE.exists() and SCHEDSTAT.exists()


class Guard:
    """Takes samples, waiting up to `patience` seconds in all for quiet, or
    taking them however busy the machine is where that is None."""

    def __init__(self, patience):
        self.patience = patience
        self.waited = 0.0
        self.discarded = 0
        self.said = float("-inf")

    def wait(self, cpu=None):
        """Return once the machine is quiet: at once where a short check finds
        it so, and otherwise once it has been quiet for a while."""
        if self.patience is None:
            return
        activity = Activity(cpu)
        time.sleep(CHECK_SECONDS)
        self.waited += CHECK_SECONDS
        if not activity.others()[2]:
            return
        quiet = 0
        while quiet < QUIET_WINDOWS:
            if self.waited >= self.patience:
                raise SystemExit(
                    f"gave up after waiting {self.waited / 3600:.1f} hours for a "
                    "quiet machine. The samples taken are kept: run "
                    "again to go on from there"
                )
            activity = Activity(cpu)
            time.sleep(WINDOW_SECONDS)
            others, core, noisy = activity.others()
            self.waited += WINDOW_SECONDS
            quiet = 0 if noisy else quiet + 1
            if noisy and time.monotonic() - self.said > 60:
                self.said = time.monotonic()
                print(
                    f"waiting for quiet: {others:.1f} threads busy, "
                    f"{core:.2f} on the core to use",
                    file=sys.stderr,
                    flush=True,
                )

    def sample(self, take, cpu=None, warm=None, drop=None):
        """What `take` measured, taken again until nothing disturbed it, each
        time after `warm` where it waited for quiet, since the core's clock
        falls while it waits. A sample during which the kernel had no huge page
        to give is disturbed too, and a few in a row end the run. `drop` is given
        each sample thrown away."""
        if self.patience is None:
            return take()
        refusals = 0
        while True:
            refused = huge_pages_refused()
            activity = Activity(cpu)
            taken = take()
            others, _, noisy = activity.others(taken["cpu_ns"] / 1e9)
            taken["others"] = round(others, 2)
            refusals = refusals + 1 if huge_pages_refused() > refused else 0
            if not noisy and not refusals:
                return taken
            self.discarded += 1
            if drop:
                drop(taken)
            if refusals == REFUSALS:
                raise SystemExit(
                    "free memory is in pieces too small for huge pages, which "
                    "slows the programs that ask for them. Restart the machine, or "
                    "join the pieces with\n"
                    "    sync; echo 3 | sudo tee /proc/sys/vm/drop_caches; "
                    "echo 1 | sudo tee /proc/sys/vm/compact_memory\n"
                    "The samples taken are kept: run again to go on from there"
                )
            self.wait(cpu)
            if warm:
                warm()
