# Faun examples

Small programs in [Faun](https://github.com/faun-lang/faun), each beside the same program in C, Rust and Go, and each measured: how long it takes to run and to compile, how much memory, and how large it is.

[The site](https://faun-lang.github.io/examples/) has them all on one page to scroll through, and the benchmarks on another. [RESULTS.md](RESULTS.md) has the numbers as tables, and [`results`](results) every published run's samples.

[`benchmarks`](benchmarks) has more programs, measured the same way but not shown on the site: a collection to test Faun against, which starts with Goose's benchmarks and adds Koka's, Lean's, Are We Fast Yet's and plb2's.

Whether a change to the compiler made its programs better is a different question, which `just eval` answers in Faun's own repo.

## Adding an example

1. Make a folder in [`examples`](examples) with a `README.md`, whose first paragraph is shown above the code, and a `main.c`, `main.rs`, `main.go` and `main.fn`. [`METHODOLOGY.md`](METHODOLOGY.md#rules-for-programs) has the rules they follow. The shorter the better: thirty lines are shown before a reader has to scroll for more.
2. Add it to [`examples.toml`](examples.toml) with its topic, the words someone might look for it by, and its sizes. If it reads a file, [`inputs.py`](inputs.py) makes it.
3. Put what it should print at its `check` size in `expected.out`, and run `just test --only NAME`.
4. Run `just bench`, which measures only what is new or changed.

## Running

```console
$ nix develop
$ just test          # build every program and check what it prints
$ just quick         # measure at small sizes and print the report
$ just bench         # measure at full size, and write RESULTS.md
$ just benchmarks    # the same for the benchmark collection
$ just serve         # show the site
$ just history       # count the newest Faun, for the history
$ just update-faun   # move to the newest Faun
```

`just quick`, `just bench` and `just benchmarks` take `--only NAME`, `--languages c,faun`, `--cpu N` and `--runs N`. `just bench` can be left running on a machine in use: see [Methodology](METHODOLOGY.md#quiet).

## What is here

- [`examples`](examples) has a folder for each example: a README saying what it does, one program per language, and the output all must print.
- [`benchmarks`](benchmarks) has a folder for each program of the benchmark collection, which [`benchmarks.toml`](benchmarks.toml) lists. Its [README](benchmarks/README.md) says what is in it and how to add to it.
- [`lib`](lib) has Faun code that several programs use, such as the generator Goose's benchmarks draw their input from. Its [README](lib/README.md) says how a program uses it.
- [`examples.toml`](examples.toml) holds each example's topic and sizes, and each language's build command.
- [`METHODOLOGY.md`](METHODOLOGY.md) has the rules for programs, what each number counts, and how `just bench` waits for a quiet machine.
- [`history`](history) has what each Faun compiler was counted to do, which [`history.py`](history.py) records. GitHub runs it each night that Faun has changed.
- [`site`](site) is the site, built by [Zola](https://www.getzola.org/). It keeps no copies: [`site_data.py`](site_data.py) gives it the numbers from `results`, the programs and READMEs from `examples`, and `METHODOLOGY.md`. `just serve` shows it, and GitHub Pages publishes it when any of them changes on main.

## Licenses

The benchmarks game's programs are under its [revised BSD license](LICENSE-benchmarks-game), and `khash.h` is under the MIT license it carries. Goose's benchmarks in `benchmarks`, the programs that follow them, and `lib/rng`, are under its [Apache license](LICENSE-goose). Those that follow Koka's and Lean's are under their Apache licenses, [Koka's](LICENSE-koka) and [Lean's](LICENSE-lean), plb2's under [CC0](LICENSE-plb2) but for its sudoku's MIT license, and Are We Fast Yet's under the terms [LICENSE-are-we-fast-yet](LICENSE-are-we-fast-yet) collects for each. The rest is under [this one](LICENSE).
