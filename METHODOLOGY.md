# Methodology

The same small programs are written in each language, checked to print the same output, and measured on one machine while nothing else is running.

Every language does the same work by the same algorithm on one thread, and none gets a hint the others are denied. The author of one of the languages, Faun, runs this site, so read it with that in mind: the [programs](programs), the harness and every sample are [open](https://github.com/faun-lang/benchmarks) to check or rerun.

## Rules for programs

- **Plain code.** A program is what a competent user of the language would write for others to read, with its standard library. There is one version in each language and no tuned one beside it. A faster way to write it is welcome where people would still write it that way, and then it replaces the old one.
- **The same algorithm and the same work,** as far as a language's own way of working allows: one whose lists never change builds new ones where others change theirs in place. Where a program measures allocation, each node is allocated on its own, not from an arena or a pool the program makes.
- **No libraries.** A program uses its language and standard library alone, so that the numbers are the language's. Work that some language would need a library for, such as big integers in C, is left out. C has no hash map, so a C program that needs one writes a small one, open addressing with linear probing.
- **One thread.** A garbage collector may start others, but they share the program's one CPU.
- **No intrinsics, no `unsafe` and no hints to the compiler,** such as `inline` or `restrict`.
- **Nothing worked out ahead of time.** A compiler may run a computation on constants once and never repeat it. So a program that repeats its work varies each run's input, by the run's number or by what the last run left.
- **Output that depends on all of the work,** so that none can be skipped. A few numbers are enough, and `expected.out` holds them.
- **Its README is its specification:** what it computes and how, what its argument means, and what it reads and prints. A sentence for each language says what that program does where they differ, naming no other language and quoting no measure.
- A missing or malformed argument is handled however reads simplest. The harness always passes one.

A program is either this repo's own or follows one from [elsewhere](origins.toml). One from elsewhere keeps its source's algorithm and work, so that the figures can be set beside the source's, but is written afresh. Its README names what it follows and says where it differs. Inputs are made from fixed seeds by [`inputs.py`](inputs.py) and [fasta](programs/fasta)'s C.

## Compilers

Every language is compiled ahead of time to a native program, Goose's by way of C, so nothing is interpreted and no JIT has to warm up. The compilers are those of the NixOS release pinned in [`flake.lock`](flake.lock), 26.11 for now, but for Faun's and Goose's, which come from their own repositories.

Each builds at the setting its own people ship with and nothing further: no link-time optimisation, no profiles, no flags tuned to a program. [`languages.toml`](languages.toml) holds each command.

- **C** and **C++:** GCC at `-O3`.
- **Rust:** `-Copt-level=3`, as `cargo build --release` passes. Bounds checks stay, and overflow checks are off.
- **Go:** `go build`, which has no levels. Bounds checks stay.
- **Zig:** `ReleaseFast`, which drops its safety checks.
- **Goose:** `goose -O2`, its highest level, then GCC as for C.
- **Faun:** `faun build`, which always optimises.

All build for x86-64-v3, the processors from 2013 on with AVX2 and FMA, and strip symbols. Libraries that come compiled, such as glibc, libstdc++ and Rust's standard library, stay as built for older processors. Nixpkgs' hardening flags are off, since C alone would pay for them.

No compiler may fuse `a*b+c` into one instruction, which rounds once instead of twice and so changes a program's last digits. Rust, Zig and Faun never do unless asked. C, C++ and the C that Goose writes are built with `-ffp-contract=off`. Go has no such switch, so its programs round a product with `float64(…)`, which stops it; no fused instruction was found in any of them. The maths libraries of C, Rust and Go may still use one inside their own functions.

## What is measured

**Running**, on one CPU, with the languages taking turns:

- **Time:** from the program's start to its exit, starting up included. Starting takes under a millisecond.
- **Memory:** peak resident memory, to about a quarter of a megabyte. The C library is most of it in the smallest programs.
- **Instructions:** those run in user space. They hold still on a busy machine, which makes them good for following one language over time, but they are not seconds.
- **How it ran:** user and system time, page faults, cycles, instructions per cycle, branch misses and cache misses, to help explain the times. The kernel counts them the same way for every language, and one it could not count for a whole run is left out.

**Compiling**, on every CPU, as compilers are used:

- **Time**, **CPU time**, **instructions** and **memory** of the compiler and every process it starts. Each build starts from a fresh copy of the source that no cache has seen. A standard library that is kept compiled is compiled beforehand; one that comes as source, as Zig's does, is compiled with each program.

**What is written and built:**

- **Binary:** the stripped program's size. Libraries it links dynamically are not counted, as C's, C++'s and Rust's C library is not.
- **Lines:** those neither blank nor only a comment.
- **Gzip:** the source without comments and extra white space, compressed, as the benchmarks game scores it. It stands for how much there is to a program, since long names and repeated lines compress to little.

Neither count of the source includes tests written among the code, as Faun's `expect` is.

Sizes are chosen so that a program about memory outgrows the machine's caches.

## Reading the figures

A figure is the median of its samples. Across programs, it is a multiple of C's on the same program, so C is 1× and less is better. On the site, any language can be picked to stand in for C. A language's overall figure is the geometric mean of its multiples, each program counted once, since that is the mean whose ranking does not depend on which language is the 1×. A [pattern](patterns.toml)'s figure is the mean of the programs that do that kind of work, and a program may do several.

The site gives a figure's least and greatest samples when it is pointed at, and a program's page the spread, which is the distance between them over the median. That is the range of what was seen, not a confidence interval. Where two ranges overlap, the figure is grey: don't read much into the difference.

Where a language runs a program at least 100 times faster than every other, its compiler has worked the program out ahead of time. That figure is marked † and left out of the language's means, which it would otherwise sway.

Everything shown is from one machine, named [on the site](https://faun-lang.github.io/benchmarks/methodology/#machine), never from two side by side. A program edited since it was measured keeps its figures until it is measured again, and the site says so.

## Quiet

Timing is only as good as the machine is idle, so `just bench` first builds every program it will measure and checks that the languages agree at the full size, and then measures only while the rest of the machine is quiet.

It counts the processor time that goes to anything else while a sample runs. A sample is thrown away, and taken again once the machine has been quiet for three seconds, if other work kept busy more than one and a half threads anywhere, or more than a twentieth of a thread on the program's own core. The limits, and how they are counted, are in [`quiet.py`](quiet.py).

The first runs after a pause are slow while caches fill and the core's clock rises: with nothing thrown away, a program's first sample was its slowest in 41% of runs, where chance gives 20%. So each program is first run for half a second unrecorded, and again after any wait.

A program is then run five times, or three where it takes over a second, and built three times, or once where that takes over a second. Samples are used again until something they depend on changes: the source, the compiler, the build command, the size, the input, the machine or how it is measured. A run that waits 12 hours for quiet gives up, and the next goes on from there.

CI builds and checks every program but times nothing, since a shared machine's times say little.
