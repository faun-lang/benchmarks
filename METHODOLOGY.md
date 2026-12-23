# Methodology

The author of one of the languages runs this. The [programs](programs), the harness and every [sample](results) are open to check and rerun.

## Programs

- The same algorithm and the same work in every language, checked against the committed output at the check size. Before timing, the selected programs must also agree with the baseline at the measured size, even when measuring just one other language.
- Written as someone who knows the language would from its documentation, warnings and linter, without a profiler. [STYLE.md](STYLE.md) has the rules.
- One thread, the standard library alone, and no intrinsics, `unsafe` or compiler hints.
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

- A figure is the median of its samples. Two are **too close to call** where their samples overlap.
- A mean is the geometric mean of a language's multiples of the baseline, each program counted once. The band around it is where it would lie 19 times in 20 with other programs like these: two standard errors either side, on a log scale.
- A program that a compiler works out ahead of time is marked †, and left out of that language's means.
- A program edited since it was measured keeps its old figures, marked, until it is measured again.

## Quiet

- Languages take turns in opposite orders on alternate rounds, each warmed up first, and only while the rest of the machine is idle. A sample that other work disturbs is taken again. [`quiet.py`](quiet.py) has the limits.
- Each program's input is copied into memory first, so no figure depends on the disk or on what its file system has cached.
- Each language's runtime asks the kernel for memory as it does for its users. Some, Faun's among them, ask for huge pages, which are faster to fill. A sample taken while the kernel had none to give is taken again, and a run that keeps finding none stops, since that slows only the languages that ask.
- Each sample of a program is started with a different amount in its environment, which moves its stack. Some programs run at quite different speeds at two addresses, and this shows both.
- A sample during which the processor ran at a lower clock than for the program's others is left out, and another taken.
- Before new samples are set beside those kept, a program of each language is timed again. Where one no longer takes the time it did, the run stops.
- A sample is used again until its source, compiler, command, input or machine changes.
- CI checks every program's output, and times nothing.
