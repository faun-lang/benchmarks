# Methodology

Faun's author runs these benchmarks, and changes to Faun's compiler are often measured on them. That isn't known to be true of any other compiler here, so read Faun's figures with that in mind. The [programs](programs), the harness and the [samples](results) are open to check and rerun.

## Programs

- Every language uses the same algorithm and does the same work. The output is checked against the committed output at the check size. Before timing, the selected programs must also agree with the baseline at the measured size, even when only one other language is measured.
- Programs are written as someone who knows the language would write them from its documentation, warnings and linter, without a profiler. [STYLE.md](STYLE.md) has the rules.
- Programs run on one thread and use only the standard library. They don't use intrinsics, `unsafe` or compiler hints.
- If a program is there to measure the size of its arrays, its specification sets the width of their numbers for every language.
- Some programs were written for this repository and chosen by its author. Others follow [suites from elsewhere](origins.toml). The two groups can give different results, so the site shows their means separately. Programs are not added or dropped because of their results.
- Inputs are generated from fixed seeds by [`inputs.py`](inputs.py) and [fasta](programs/fasta).
- If a language can't follow a step, it does the nearest thing its users would do, and the program's specification describes the difference.

## Compilers

- Each language uses its own release setting, from [`languages.toml`](languages.toml), without link-time optimisation, profiles or flags for single programs.
- All languages target the same processor level. Libraries that come compiled are used as built, and Nixpkgs' hardening flags are off.
- Compilers may not fuse `a*b+c` into one instruction, because that would change the last digits.

## Measures

| Measure  | What it is                                                      |
| -------- | --------------------------------------------------------------- |
| Time     | From start to exit, on one CPU                                  |
| Memory   | Peak resident memory                                            |
| Build    | Compile and link, except a standard library that comes compiled |
| Binary   | The stripped program, without shared libraries                  |
| Source   | Gzipped, without comments, extra white space or tests           |
| Counters | What the kernel counts, in the same way for each language       |

## Figures

- A figure is the median of its samples. There are five runs, or three if a run takes over a second. There are three builds, or one if a build takes over a second.
- Two figures are **too close to call** if their samples overlap. Two times are also too close to call if they are within 3% of each other, because the harness lets the machine drift by that much from one day to another, which the samples of a single day don't show.
- A mean is the geometric mean of a language's multiples of the baseline, with each program counted once. The band around it is a 95% confidence interval: two standard errors either side on a log scale, as if these programs were drawn at random. They weren't, and a different choice of programs could move a mean by more.
- A program that a language runs at least 20 times faster than every other language, or at least 20 times slower, is marked †, and left out of that language's means. A gap that wide suggests that the languages are not doing the same work: a compiler that far ahead has skipped or shared most of it. Smaller differences are counted as usual.
- The mean of memory leaves out programs for which the baseline needs under 10 MB. Most of that memory is what an empty program uses, including its C library.
- A program edited since it was measured keeps its old figures until it is measured again. Those figures are marked, and so are the means that include them.

## Quiet

- Samples are taken only while the rest of the machine is idle. Languages take turns, in opposite orders on alternate rounds, and each is warmed up first. A sample that other work disturbs is dropped and taken again. [`quiet.py`](quiet.py) has the limits.
- Each program's input is copied into memory first, so the disk and the file system's cache don't affect the figures.
- Each language's runtime asks the kernel for memory as it does for its users. Some runtimes, including Faun's, ask for huge pages, which are faster to fill. If the kernel has none to give, the sample is taken again, because the shortage slows only the languages that ask. A run that keeps finding none stops. The results record whether the kernel gives huge pages to every program or only to those that ask, because this affects how the languages compare.
- Each sample of a program starts with a different amount of data in its environment, which moves its stack. Some programs run at quite different speeds depending on the stack's address, and the samples then show both speeds.
- A sample is dropped and taken again if it ran at least 5% fewer of the program's own cycles per second than the best sample. The usual cause is a lower processor clock, but extra time in the kernel looks the same.
- Dropped samples are kept in the results next to those that count. Older results don't have them.
- Before new samples are added to earlier ones, one program in each language is timed again, including the languages not being measured. The results record how each one did. If any of them no longer takes the time it did, the run stops.
- A sample is reused until its source, compiler, command, input or machine changes.
- CI checks every program's output, but doesn't time anything.
