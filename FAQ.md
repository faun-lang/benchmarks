# Questions

## Why is C the baseline?

C is in every program, so every language is compared with it on the same work. 1× is C, and lower is better. [How the figures are made](METHODOLOGY.md#what-is-measured).

## Why the geometric mean?

The figures are ratios, and the geometric mean is the one mean of ratios whose ranking doesn't depend on the baseline: 2× slower on one program and 2× faster on another average to 1×. Programs are averaged within each suite first, then the suites, so a suite of many programs counts no more than one of few.

## Why not each language's fastest program, as the benchmarks game does?

The figures measure each language as most people write it: one plain program per language, with no intrinsics, hand-tuning or custom allocators. Faster programs are kept as tuned versions and shown apart, on [Plain and tuned](METHODOLOGY.md#plain-and-tuned-versions).

## What hardware and flags?

One AMD Ryzen 9 9950X on Linux, every compiler at its release setting for x86-64-v3 (AVX2, FMA and BMI2), binaries stripped. No compiler fuses `a*b+c` on its own, so every language gets the same answers: C is built with `-ffp-contract=off`, and Go's products are wrapped in `float64()`. [Compilers and flags](METHODOLOGY.md#what-is-measured).

## Why does Faun show figures like 1/60,000×?

Classic programs such as the benchmarks game's binary-trees are kept as their authors wrote them, and their rounds repeat the same work. Faun's optimizer sees that and does the work once. It is left in on purpose, since that is the program people write, and a compiler that does it has earned the result. [Rules for programs](METHODOLOGY.md#rules-for-programs).

## Is Faun's author running this?

Yes, so read it with that bias in mind. The same rules apply to every language, and the programs, the harness and every sample are [open](https://github.com/faun-lang/benchmarks) to check or rerun.

## How quiet is the machine?

Each program runs pinned to one CPU after three quiet seconds and half a second of runs that are thrown away, so that the core's clock is up. A sample is thrown away and taken again when, during it, other work used more than 1.5 threads on the machine or a twentieth of a thread on its core. [Quiet](METHODOLOGY.md#quiet).

## Can I submit a faster program?

Yes, as a tuned version beside the plain one, such as `tuned.c`: it must print the same output by the same algorithm, and anything else goes. See [Tuned versions](README.md#tuned-versions).

## Why these languages, and can you add mine?

They are compiled ahead of time to native code, as Faun is. Adding one is an entry in `languages.toml`, its compiler in the flake, and a program in each folder: see [Adding a language](README.md#adding-a-language).

## Why isn't multithreading, startup or energy measured?

Every program runs on one thread, so the figures compare code generation and runtimes rather than schedulers. Startup is included in each run's time; a program that only printed a line took under a millisecond. Energy isn't measured.
