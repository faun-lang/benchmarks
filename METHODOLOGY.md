# Methodology

Faun's author runs this, and Faun's compiler is developed with these programs at hand: its changes are often measured on them. No other compiler here is known to be. Read Faun's figures with that in mind. The [programs](programs), the harness and the [samples](results) are open to check and rerun.

## Programs

- The same algorithm and the same work in every language, checked against the committed output at the check size. Before timing, the selected programs must also agree with the baseline at the measured size, even when measuring just one other language.
- Written as someone who knows the language would from its documentation, warnings and linter, without a profiler. [STYLE.md](STYLE.md) has the rules.
- One thread, the standard library alone, and no intrinsics, `unsafe` or compiler hints.
- Where the size of its arrays is what a program measures, its specification says how wide their numbers are, and every language keeps to it.
- Some are this repo's own, chosen by its author, and others follow [suites from elsewhere](origins.toml). The site gives the means of each apart, since they differ. How a program turns out is no reason to add it or drop it.
- Inputs come from fixed seeds, by [`inputs.py`](inputs.py) and [fasta](programs/fasta).
- Where a language can't follow a step, it does the nearest thing its users would, and the program's specification says so.

## Compilers

- Each language's own release setting, from [`languages.toml`](languages.toml): no link-time optimisation, profiles or flags for one program.
- The same processor level for all. Libraries that come compiled stay as built, and Nixpkgs' hardening flags are off.
- No fusing of `a*b+c` into one instruction, which would change the last digits.

## Measures

| Measure  | What it is                                                |
| -------- | --------------------------------------------------------- |
| Time     | From start to exit, on one CPU                            |
| Memory   | Peak resident memory                                      |
| Build    | Compile and link, all but a compiled standard library     |
| Binary   | The stripped program, without shared libraries            |
| Source   | Gzipped, without comments, extra white space or tests     |
| Counters | What the kernel counts, in the same way for each language |

## Figures

- A figure is the median of its samples: five runs, or three of a program that takes over a second, and three builds, or one of a compiler that takes over a second.
- Two figures are **too close to call** where their samples overlap or, of times, where they are within 3% of each other. The harness lets the machine drift by that much between one day's samples and another's, which the samples of one day do not show.
- A mean is the geometric mean of a language's multiples of the baseline, each program counted once. The band around it is a 95% confidence interval, two standard errors either side on a log scale, as if these programs were drawn at random. They were not: another choice of programs could move a mean by more.
- A program that a language runs at least 100 times faster than every other is marked †, and left out of that language's means. Its compiler has found a way to skip or share most of the work, so its time is not of the same work. A smaller saving of that kind counts like any other.
- The mean of memory leaves out programs for which the baseline needs under 10 MB. What those use is mostly what an empty program does, its C library among it.
- A program edited since it was measured keeps its old figures until it is measured again. They are marked, and so is a mean that rests on one.

## Quiet

- Languages take turns in opposite orders on alternate rounds, each warmed up first, and only while the rest of the machine is idle. A sample that other work disturbs is dropped and taken again. [`quiet.py`](quiet.py) has the limits.
- Each program's input is copied into memory first, so no figure depends on the disk or on what its file system has cached.
- Each language's runtime asks the kernel for memory as it does for its users. Some, Faun's among them, ask for huge pages, which are faster to fill. A sample taken while the kernel had none to give is taken again, and a run that keeps finding none stops, since that slows only the languages that ask. The results say whether the kernel gives them to every program or only to those that ask, which bears on how the languages compare.
- Each sample of a program is started with a different amount in its environment, which moves its stack. Some programs run at quite different speeds at two addresses, and this shows both.
- A sample that got through at least 5% fewer of the program's own cycles a second than its best is dropped, and another taken. Mostly the processor ran at a lower clock, but more time in the kernel looks the same.
- The results keep the samples dropped beside those that count. Results from before they did have only the latter.
- Before new samples are set beside those kept, a program of each language is timed again, of the languages not being measured too. The results say how each did. Where one no longer takes the time it did, the run stops.
- A sample is used again until its source, compiler, command, input or machine changes.
- CI checks every program's output, and times nothing.
