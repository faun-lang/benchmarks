# Methodology

The same small programs are written in each language, checked to print the same output, and measured on one machine while nothing else is running.

## Where the programs come from

Each [suite](suites) says where its programs come from and how they differ from the source: the tour is this repo's own, and the rest follow the benchmarks game, Goose, Koka, Are We Fast Yet and plb2, and formats measures digests and JSON. Inputs are made from fixed seeds by [`inputs.py`](inputs.py) and [fasta](suites/benchmarks-game/fasta)'s C.

A suite taken from elsewhere keeps its source's programs as they are spelled there, in every language the source has, so that each is the program its authors wrote and not a port of ours. They are changed only where this repo runs them differently, such as taking the size as an argument, or to fix a bug, and the suite's README lists each change. Where the source has no program in a language, the suite's README says whose program stands in.

## Libraries

A program may use a library where the people who write that language would reach for one: a simple, common one, such as GMP for big integers in C, a well-known crate in Rust or module in Go, or one of Faun's own in the faun-lang organisation. Nothing niche, and nothing written for the benchmark. A suite taken from elsewhere uses what its source's program uses. Each program's README names any library it uses, and where one is used the numbers are partly the library's, as a big-integer program's are GMP's.

Every library comes through the flake, from nixpkgs, a pinned flake input, or a Cargo or Go lockfile vendored by Nix, so that every build is the same and needs no network.

## Compiled ahead of time

Every language here is compiled ahead of time to a native program, Goose's by way of C. None is interpreted and none has a JIT to warm up, so a program runs at full speed from its first instruction. Its time is the whole run, from its start to its exit, starting up included. Starting up is small: the [greeting](suites/tour/greeting), which does nothing else, takes under a millisecond in every language, where the other programs at full size take from a tenth of a second to several seconds.

## Rules for programs

- One program per language. In this repo's own programs, written plainly, as one would in code others will read; a suite taken from elsewhere keeps its source's, as [above](#where-the-programs-come-from) says. Where Faun's is slow, the compiler is what should change.
- The same algorithm and the same work, as far as a language's own way of working allows: in quicksort Faun builds new lists, where the others sort in place. In binary-trees every node is a heap allocation, the leaves among them, or taken from an arena where the game's program uses one; in k-nucleotide each length of run is counted in a pass of its own, into a hash map, keyed as each of the game's programs keys it: by the bases packed into a 64-bit word in C, as bytes in Rust and as a string in Go. Faun packs them as C does.
- One thread. Go's garbage collector may start others, which share the one CPU.
- No intrinsics, no `unsafe`, and in this repo's own programs no hints to the compiler. A program from elsewhere keeps its source's hints, such as plb2's `inline` and the k-nucleotide C's OpenMP pragmas, which do nothing in a build without OpenMP.
- No run is a computation that could be worked out once for all. Faun works out a pure computation on constants only once, when it compiles the program, and would then repeat nothing: so a program that does the same work several times varies each run's input, by the run's number or by what the run before left, in every language. Koka's cfold starts each round's numbers from its number, and Are We Fast Yet's json, towers, richards and havlak do likewise.
- A library only as [Libraries](#libraries) says. C has no hash map, so its k-nucleotide, word-frequency and access-log use klib's `khash.h`, and Goose's words in C does too, where Goose's C++ uses the standard map. The game's k-nucleotide C also brings its own cheap hash function, where Rust, Go and Faun use their default.
- A program handles a missing or malformed argument however reads simplest, with a default, by exiting 0 or with an error, and programs need not agree, since the harness always passes one. A program from elsewhere reads it as its source does, where its source reads one.
- A tour program is something people write themselves. Where a library is what anyone would use, as for JSON, the tour has no program of writing it by hand. Quicksort and the binary search tree are the exceptions. Anyone would use a library's, but they show a language well in a few lines.

## What is measured

**Running**, pinned to one CPU with the languages taking turns:

- **Time:** elapsed, from the program's start to its exit.
- **Instructions:** run in user space. They hold still on a busy machine, so they are good for following one language over time. They are not seconds, so compare languages by time.
- **Memory:** peak resident memory. The kernel's count can be off by about a quarter of a megabyte. C and Rust load the C library, which is most of what the greeting shows; Faun has none.
- **Binary:** the stripped program's size. C and Rust link the C library dynamically, so it is not counted; Go's and Faun's programs stand alone.
- **Source**, two ways:
  - **Lines:** those that are neither blank nor only a comment. It is the count most people mean, but it rewards long lines.
  - **Gzip:** comments removed, white space collapsed, and the rest compressed by gzip at its lowest level, as the benchmarks game scores it. It stands for how long and intricate a program is, since long names and repeated lines compress to little.

A program's `full` size is large enough that its data outgrows the machine's caches where the program is about memory, such as building trees or lists, so its time shows memory as well as arithmetic. Programs that work on a few values, such as n-body and fannkuch-redux, are small by nature.

**Compiling**, on every CPU, as compilers are used:

- **Time**, **CPU time** and **instructions:** of the compiler and every process it starts, the assembler and linker among them.
- **Memory:** the peak of all those processes together, from a cgroup of their own. It leaves out files already in the page cache, so a compiler's own code is mostly not counted.

Every build starts from a fresh copy of the source that no cache has seen. Standard libraries are compiled already: C's and Rust's come that way, and Go's is built once before anything is measured. Faun has no such library and compiles what a program uses of its own each time. A library a Faun program depends on by URL is downloaded into the compiler's cache when the program is first checked, before anything is measured, so a build reads it from disk. Other libraries are built already, as GMP comes from nixpkgs, but for Rust's crates, which Cargo builds with the program, as it would for anyone building it fresh.

Every compiler builds for baseline x86-64 at its usual release setting. Nixpkgs' hardening flags are turned off, since C alone would pay for them.

Each figure reported is the median of its samples. Beside it is how many times the best language's it is, the best being whichever did best on that program. A suite's figure is the geometric mean of its programs', or of its topics' means where it has topics, and the figure across suites the mean of the suites', so that a suite of many programs counts for no more than one of few. On a program's page the dots on a bar are its samples, joined from the lowest to the highest. That is the range of what was seen, not a confidence interval, so where two lines overlap, don't read much into the difference. The files in [`results`](results) keep every sample, and describe the machine.

The site draws a chart for each program and each measure, with a bar for each language beside the others, none stacked on another, and times in seconds or a part of one. Where the largest value is more than twenty times the least, as binaries and memory often are, the bars are on a log scale, and the chart says so.

## Machines

Every run so far was on one x86-64 machine, which the site's footer and the methodology page name. Each file in [`results`](results) names its machine, and the report and the site show the newest run's machine alone, never times from two machines side by side. A run on another machine can be published beside the others, and `just site FILE` shows it. That waits on Faun: its native targets are x86-64 Linux and AArch64 macOS, and the measuring reads Linux's counters, so an Arm machine needs Faun to build for AArch64 Linux first.

## History

The history follows Faun alone, from one compiler to the next. A time would have to come from one quiet machine, and that machine would have to be kept, so it counts instead:

- **Instructions**, of the program and of the compiler, as [Valgrind](https://valgrind.org/) counts them. They are the same on any machine, however busy, to within a few thousandths of a percent for the compiler.
- **Memory**, the median peak of five runs. It depends on the machine: GitHub's reports about a tenth more for the compiler than the one the benchmarks run on. So it is compared only between compilers counted on the same kind, which each file names.
- The **size** of the program.

It counts the programs of the tour and the benchmarks game, the suites whose `suite.toml` says `history = true`, at their `quick` size. The greeting has none, and is left out, since it does so little that the machine shows in its instructions. Fewer instructions is usually faster, but not always, since some take longer than others and memory takes longest of all. That is what the benchmarks' times are for.

A job on GitHub looks each night for a new commit to Faun, and counts it when there is one. The counts are in [`history`](history), a file for each compiler, named by its date and commit. `just history COMMIT` counts any other.

A program is compared with itself only while its source and its size stay the same. The line for all of them together moves by how the programs that two compilers share have changed, so adding or rewriting one doesn't move it, and nor does memory counted on another kind of machine.

## Quiet

`just bench` measures only while the rest of the machine is quiet. It waits for ten quiet seconds, then watches how much processor time goes to anything else while each sample runs. A sample is thrown away, and taken again after the next quiet spell, when other work kept busy:

- more than one and a half threads, anywhere on the machine, or
- more than a twentieth of a thread on the core the program is pinned to, its other thread included.

A run waits up to 12 hours in all, or `--wait HOURS`, then gives up and publishes nothing. Its samples are kept after each one, so running it again goes on from where it stopped, even after a reboot. Published samples are used again too, so a run measures only what is new. A sample is used again only while the program, its compiler, its size and the machine are the same; `--restart` measures everything anew. `--noisy` measures regardless, and the report says so; `just quick` does this. The limits are in [`quiet.py`](quiet.py).

CI builds and checks every program but times nothing, since a shared machine's times say little.
