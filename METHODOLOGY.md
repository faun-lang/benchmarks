# Methodology

The same small programs are written in each language, checked to print the same output, and measured on one machine while nothing else is running.

So that no language is favoured, every language does the same work by the same algorithm on one thread, and no language's programs get hints the others are denied. The rules below say this in full. The site is run by Faun's author, so read it with that in mind: the same rules apply to every language, and the programs, the harness and every sample are [open](https://github.com/faun-lang/benchmarks) to check or rerun.

## Where the programs come from

Each program is a folder in [`programs`](programs): a README that says what it does and how each language's program differs, one source for each language, the output they must all print, and a `program.toml`. That names its patterns, from [`patterns.toml`](patterns.toml), the kinds of work it does, such as allocation or floating-point arithmetic, the one it mostly does first; and its origin, from [`origins.toml`](origins.toml), a project whose benchmark it follows or this repo itself. Each origin's folder in [`origins`](origins) has a README that says how its programs differ from their source, and the license they are under. Inputs are made from fixed seeds by [`inputs.py`](inputs.py) and [fasta](programs/fasta)'s C.

A program from elsewhere keeps its source's algorithm and the work it does, so that its figures can be set beside the source's, and names in its first lines whose program it follows. Beyond that it is this repo's to write: it may be rewritten to read as each language's people would write it, and its README says where it differs from its source.

## Libraries

A program uses its language and standard library, and nothing from outside them, so that the numbers are the language's and not a library's. A program whose work is a library's, such as big integers in C, is left out.

## Compiled ahead of time

Every language here is compiled ahead of time to a native program, Goose's by way of C. None is interpreted and none has a JIT to warm up, so nothing in a program speeds up as it runs; what a first run still warms is the machine, which is why half a second of runs is thrown away before the samples (see [Quiet](#quiet)). Its time is the whole run, from its start to its exit, starting up included. Starting up is small: a program that only printed a line, measured until it was dropped as too simple to compare languages by, took under a millisecond in every language then measured, far less than the programs here take at full size.

## Compilers

Each compiler is the one the newest NixOS release ships, 26.11 for now, pinned in [`flake.lock`](flake.lock) with the rest of the shell; Faun's and Goose's come from their own repositories at the commits locked there, Faun's built with the nixpkgs its repository pins, as it builds itself. A newer release is a `nix flake update`, measured again as the [README](README.md) says, and each file in [`results`](results) names every compiler's version, as the report does with the command that built each language.

Every compiler builds at the setting its own people ship with, and nothing further: no link-time optimisation, no profile-guided optimisation, no flags tuned to a program. [`languages.toml`](languages.toml) holds each command.

- **C** and **C++:** GCC at `-O3`, the setting release builds use for speed. Symbols are stripped, as in every language, so that binary sizes compare.
- **Rust:** `rustc -Copt-level=3`, which is what `cargo build --release` passes: overflow checks and debug assertions off, sixteen codegen units, no link-time optimisation. Bounds checks stay, as they do in every Rust release build.
- **Go:** `go build`, as Go has no optimisation levels; its bounds checks stay, as Rust's do.
- **Zig:** `ReleaseFast`, which drops Zig's safety checks, as C's `-O3` never had them.
- **Goose:** `goose -O2`, its highest level, then GCC at `-O3` on the C it writes, with the flags C has.
- **Faun:** `faun build`, which always optimises.

Every compiler builds for x86-64-v3 at its usual release setting: the instructions of processors from 2013 on, AVX2, FMA and BMI2 among them, which any x86-64 machine of the last decade runs. A library that comes compiled, as C's glibc, C++'s libstdc++ and Rust's standard library do, stays as built for baseline x86-64; only what is compiled with the program is built for x86-64-v3. Nixpkgs' hardening flags are turned off, since C alone would pay for them.

No compiler fuses `a*b+c` into one instruction on its own, so every language gets the same answers. A fused multiply-add rounds once where the two operations round twice, so it can change a program's last digits, and whether it happens would depend on the compiler. Rust, Zig and Faun never fuse unless asked; C and C++ are built with `-ffp-contract=off`, as GCC otherwise fuses, and so is the C that Goose writes. Go has no such switch and fuses wherever it can, even across a function it inlines, so its programs round a product with `float64(…)`, which its specification says stops it; a look through every Go program's code at x86-64-v3 found no fused instruction left. Libraries are another matter: C and Rust still call glibc's maths functions, which pick versions that use FMA when the processor has it, as Go's maths library, compiled for x86-64-v3 with the program, fuses inside its own functions.

## Plain and tuned versions

Every program has one plain version in each of its languages, and may have tuned ones.

- **Plain**, required: straightforward code that a competent user of the language would write, with no intrinsics, no hand-tuning and no custom allocators. In this repo's own programs it is written as one would write code others will read; a program from elsewhere keeps its source's algorithm, as [above](#where-the-programs-come-from) says. It is the file named as the language's `source` in [`languages.toml`](languages.toml), such as `main.c`, and only plain versions are in the figures across programs: the overall table, the chart of every program, and the means of patterns and origins.
- **Tuned**, optional: any number per language per program, each named `tuned` and the language's extension, or `tuned` followed by a few letters or digits, as `tuned.c`, `tuned2.c` or `tunedsimd.c`. A tuned version must print the same output by the same algorithm; anything else goes, from arenas to intrinsics. Each is checked, built and measured as a language of its own, such as `c-tuned`, and shown on its program's page and its language's, and in the site's view of plain and tuned, which gives the speedup a tuned version gets over its plain one, program by program.

Faster programs are welcome as tuned versions: a tuned version that beats the others shows what expertise buys in that language, without changing what its plain version says about the language as most people write it.

## Rules for programs

- A program's README is its specification: what it computes, what its argument means, what it reads and what it prints, and the algorithm. Each language's source is that program as the language's own people would write it, plainly, with its standard library. A source opens with a one-line comment, and the README says the rest. A program after another's, such as the benchmarks game's, keeps that program's work and output but not its code.
- One plain program per language, as [Plain and tuned versions](#plain-and-tuned-versions) says.
- The same algorithm and the same work, as far as a language's own way of working allows: a language whose lists never change builds new ones where the others change theirs in place. Where a program measures allocation, every language allocates each node on its own, as the README says, rather than from an arena or a pool of its own making. Each program's README says how its languages differ.
- One thread. Go's garbage collector may start others, which share the one CPU.
- No intrinsics, no `unsafe` and no hints to the compiler, such as `inline` or `restrict`.
- No run is a computation that could be worked out once for all. A compiler may work out a pure computation on constants when it compiles the program, and would then repeat nothing: so a program that does the same work several times varies each run's input, by the run's number or by what the run before left, in every language. A time that far ahead of every other language's is left out of the means, as [What is measured](#what-is-measured) says.
- What a program prints depends on all of its work, so that none of it can be left out, and is checked against `expected.out`. A few numbers are enough.
- No library, as [Libraries](#libraries) says. C has no hash map, so a C program that needs one has a small one of its own, open addressing with linear probing.
- A program handles a missing or malformed argument however reads simplest, with a default, by exiting 0 or with an error, and programs need not agree, since the harness always passes one.

## What is measured

**Running**, pinned to one CPU with the languages taking turns:

- **Time:** elapsed, from the program's start to its exit.
- **Instructions:** run in user space. They hold still on a busy machine, so they are good for following one language over time. They are not seconds, so compare languages by time.
- **Memory:** peak resident memory. The kernel's count can be off by about a quarter of a megabyte. C, C++ and Rust load the C library, which is most of the memory of the smallest programs.
- **How it ran**, below those on each program's page, to help explain the times. Each is counted the same way for every language, by the kernel, from outside the program:
  - **User and system time:** processor time in the program's own code and in the kernel on its behalf, such as mapping the memory it asks for.
  - **Page faults:** minor ones, pages mapped as the program first touches them, which grow with the memory it takes; major ones, waits for the disk, which a program here should not have.
  - **Cycles** and **instructions per cycle:** the processor's cycles in user space, and the instructions over them, which shows how well a program keeps the processor busy. It is worked out from the samples, not kept.
  - **Branch misses:** branches the processor guessed wrong, each costing a refill of its pipeline.
  - **L1 data and last-level cache misses:** reads that missed the first cache, and those that missed every cache and went to memory, which is where a program about memory spends its time.

  Cycles, instructions and branch misses are counted together, and the cache misses together, so each group covers the same span. A processor has only a few counters, and another program, such as one watching the machine, may hold some; a group that could not be counted for the whole run is left out rather than estimated.
- **Binary:** the stripped program's size. C, C++ and Rust link the C library dynamically, and C++ its own standard library too, so neither is counted; a program that links no library dynamically, as Go's and Zig's do, counts all of its code.
- **Source**, two ways, leaving out Faun's `expect` tests, as Go's and Rust's tests in files of their own are not:
  - **Lines:** those that are neither blank nor only a comment. It is the count most people mean, but it rewards long lines.
  - **Gzip:** comments removed, white space collapsed, and the rest compressed by gzip at its lowest level, as the benchmarks game scores it. It stands for how long and intricate a program is, since long names and repeated lines compress to little.

A program's `full` size is large enough that its data outgrows the machine's caches where the program is about memory, such as building trees or lists, so its time shows memory as well as arithmetic. Programs that work on a few values, such as n-body and fannkuch-redux, are small by nature.

**Compiling**, on every CPU, as compilers are used:

- **Time**, **CPU time** and **instructions:** of the compiler and every process it starts, the assembler and linker among them.
- **Memory:** the peak of all those processes together, from a cgroup of their own. It leaves out files already in the page cache, so a compiler's own code is mostly not counted. It is kept in the results files but not shown on the site.

Every build starts from a fresh copy of the source that no cache has seen. Standard libraries are compiled already where a language's compiler keeps them compiled: C's and Rust's come that way, and Go's is built once before anything is measured. A compiler that keeps none compiles what a program uses of its standard library each time, as Zig's does, though its runtime, compiler_rt, is built once into its cache before anything is measured, as Go's library is.

Each figure reported is the median of its samples. On a program's page, one table gives each language's medians in their units, each with its multiple of C's in its tip, and a second how it ran: how many runs, how far apart they were, and the kernel's and CPU's counts. Across programs, each language's figure is a multiple of C's on each program, so C is 1× and less than 1× is better than C; C is in every program, so every language is compared with it on the same work. A language's figure across programs is the geometric mean of its multiples on the programs it has, each counted once, the one mean of ratios whose ranking does not depend on the baseline. A pattern's figure is the geometric mean of the programs that do it, so a program that does several counts in each of their rows, and an origin's that of its programs. A language's figures on a program it runs at least 100 times faster than every other language are left out of its means, and marked † wherever they are shown. A lead that large is not faster code but work done once: the compiler worked out what the program computes, or found that it need not build what it builds, so the program measures nothing of how the language runs it. Since a geometric mean gives each program an equal say, one such program would otherwise outweigh the rest: a lead of 100 times on one program of ten moves the mean 1.6 times, and a lead of thousands far more. The rule is the same for every language, and the line is far beyond what a better compiler or library gains on work it does do. A language need not have every program: its figures are over those it has, each a multiple of C's on the same work. Each pattern's and origin's [page](programs) breaks its figures down by program. A run time's tip gives the range of its runs, from the fastest to the slowest, and the spread is that range over the median. That is the range of what was seen, not a confidence interval, so where two ranges overlap, don't read much into the difference. With one to five samples there is no distribution to draw, so there are no box or violin plots. On the front page a dot is one program's multiple of C's, on a log scale, and the tick across a row is the language's mean across programs. The files in [`results`](results) keep every sample, and describe the machine.

The site draws a chart for each program and each measure, with a bar for each language beside the others, none stacked on another, and times in seconds or a part of one. Where the largest value is more than twenty times the least, as binaries and memory often are, the bars are on a log scale, and the chart says so.

## Machines

Every run so far was on one x86-64 machine, which the site's footer and the methodology page name. Each file in [`results`](results) names its machine, and the report and the site show the newest run's machine alone, never times from two machines side by side. A run on another machine can be published beside the others, and `python3 site_data.py FILE` gives the site its numbers. The measuring reads Linux's counters, so another machine must run Linux, on a processor every language here can build for.

## Quiet

`just bench` first builds every program it has something to measure in, in each of its languages, and checks what it prints, at its check size and, where there is no committed output, that the languages agree at its full size, in parallel on every core but the one programs run on. Only then does it measure, so nothing of its own runs beside a sample. A program whose samples are all kept, in every language, is neither built nor checked, so a run with nothing new to measure takes seconds.

It measures only while the rest of the machine is quiet. It checks for three tenths of a second that the machine is quiet, and where it is not, waits until it has been quiet for three seconds in a row. Then it counts how much processor time goes to anything else while each sample runs, over the sample's own span however short. A sample is thrown away, and taken again after the next quiet spell, when other work kept busy:

- more than one and a half threads, anywhere on the machine, or
- more than a twentieth of a thread on the core the program is pinned to, its other thread included,

beyond a hundredth of a second for starting the sample and the counters' tick. The machine's work is the root cgroup's `usage_usec` in `/sys/fs/cgroup/cpu.stat`, current to a tick. The core's is each of its threads' run time in `/proc/schedstat`, in nanoseconds; since that counts a task's time when it leaves the CPU, work the machine has counted and no CPU has yet is counted on the core too, as it may be there.

A run waits up to 12 hours in all, then gives up and publishes nothing. Its samples are kept after each one, so running it again goes on from where it stopped, even after a reboot. Published samples are used again too, so a run measures only what is new. A build's samples are used again only while the program's sources, its build command, its compiler and that compiler's version, its size, the machine, the measuring tool, the limits of what counts as quiet and the builds' warm-up are the same; a program's run samples, only while its build's are, and its CPU, its input, the limits and the runs' warm-up too. So a change to how programs run does not time every build again. Rewriting how `quiet.py` applies those limits does not count, so it does not throw every sample away. The same checkout gives every sample the same fingerprint in every shell, and a test checks that. Before a program's first sample in a language, and again after any wait for quiet, it is run, or built, again and again for half a second, at least once, and those are thrown away. In the run of 2026-12-15, with nothing thrown away, the first of a program's samples was its slowest in 41% of runs and 26% of builds, where chance gives 20%, as the page cache took in its binary and input and the processor's caches and clock settled. One run thrown away was not enough for a program of a few milliseconds: after the wait for quiet the core starts at a low clock, and such a program ends before it rises, so measured alone, with no other language's runs to keep the core busy, it ran up to a fifth slower than back to back. Each program and language has five samples of running, or three where its first took over a second, and three of compiling, or one where it took over a second, since a long sample varies less: in the run of 2026-12-16 the first of five builds over a second was never more than 2% from their median. The limits are in [`quiet.py`](quiet.py). Some early runs were measured without waiting for quiet, and the report and the site say so where they are shown.

CI builds and checks every program but times nothing, since a shared machine's times say little.
