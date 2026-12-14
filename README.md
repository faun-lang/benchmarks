# Benchmarks

Benchmarks of compiled languages: the same programs in C, Rust, Go, Goose and [Faun](https://github.com/faun-lang/faun), each measured: how long it takes to run and to compile, how much memory, and how large it is.

They are kept by the author of Faun. [METHODOLOGY.md](METHODOLOGY.md) says how the comparison is kept fair: programs taken from elsewhere stay as their authors wrote them, and every language does the same work by the same algorithm, on one thread, on a quiet machine.

[The site](https://faun-lang.github.io/benchmarks/) has every suite's measurements, and each program's code. [RESULTS.md](RESULTS.md) has the numbers as tables, and [`results`](results) every published run's samples. [Faun's site](https://github.com/faun-lang/faun) shows the everyday programs as examples of Faun.

Every language is compiled ahead of time to a native program, so the times are of each language and its compiler doing the work, starting up included. A program uses a library only where that language's people would, a common one such as GMP for big integers, and its README names it. [METHODOLOGY.md](METHODOLOGY.md) says why, and what is measured.

Whether a change to the compiler made its programs better is a different question, which `just eval` answers in Faun's own repo.

## Suites

Each folder in [`suites`](suites) holds programs from one source, and its README says where they come from and how they differ from it:

- [`everyday`](suites/everyday): this repo's own small programs of everyday kinds, grouped by topic.
- [`benchmarks-game`](suites/benchmarks-game): the Computer Language Benchmarks Game's.
- [`goose`](suites/goose): Goose's benchmarks of building values in place, against expert C and Rust as well.
- [`koka`](suites/koka): Koka's benchmarks of reference counting and reuse in place.
- [`are-we-fast-yet`](suites/are-we-fast-yet): Are We Fast Yet's larger programs.
- [`plb2`](suites/plb2): Attractive Chaos's programming language benchmark v2.
- [`formats`](suites/formats): MD5, SHA-256 and JSON, through the standard library where a language has one.

A program is named `suite/program` everywhere: in the results, in `--only`, and on the site. Each suite counts the same in the figures across suites, however many programs it has: a suite's figure is the geometric mean of its programs, or of its topics' means where it has topics, and the overall figure is the mean of the suites'.

[`playlists.toml`](playlists.toml) gathers programs from several suites by their tags, such as those that allocate or that work on floats. A playlist is a view, measured as the suites are, with a page on the site.

## Adding a program

1. Make a folder in a suite with a `README.md`, whose first paragraph is the program's summary, and a source for each of the suite's languages: `main.c`, `main.rs`, `main.go`, `main.fn`, or `expert.c` and `main.goose` where the suite has those rows. [`METHODOLOGY.md`](METHODOLOGY.md#rules-for-programs) has the rules they follow.
2. Add it to the suite's `suite.toml` with its sizes and tags, and in `everyday` its topic. A size is the program's argument, or, with `input`, that of the file made for it to read: `fasta` by [fasta](suites/benchmarks-game/fasta)'s C and the rest by [`inputs.py`](inputs.py). `file` is one of the program's own files to read; a program reads it on standard input, or, with `by_name`, opens it itself, its name being the argument. One with no sizes takes `args`, or nothing, and is measured but left out of the means, since it does no work.
3. Put what it should print at its `check` size in `expected.out`, and run `just test --only suite/program`. `quick` is for trying a change here, and `full` is what is published.
4. Run `just bench --only suite/program`, which measures only what is new or changed.

A new suite is a folder with a `suite.toml` (its name, description, upstream, license file, languages in the order its tables show them, its place among the suites, and its programs), a README and its license. [`languages.toml`](languages.toml) has every language a suite can use, and how each is built.

## Running

```console
$ nix develop
$ just test          # build every program and check what it prints
$ just quick         # measure at small sizes and print the report
$ just bench         # measure at full size, and write RESULTS.md
$ just compare       # what changed in Faun's programs in the newest run
$ just serve         # show the site
$ just update-faun   # move to the newest Faun
```

`just test`, `just quick` and `just bench` take `--only` with a program (`goose/tree`, or `tree` where only one suite has it), a suite (`koka`), a playlist (`allocation`), or several apart by commas, and `--languages c,faun`. `just quick` and `just bench` take `--cpu N` and `--runs N` too. `just bench` can be left running on a machine in use: see [Methodology](METHODOLOGY.md#quiet). Each run is a file in `results`, and the report and the site show each program's newest measures, so a run of one suite leaves the others as they were.

To measure a new compiler, `just update-faun`, then `nix develop -c just bench`, which keeps the results before beside the new ones. `just compare` then shows what changed in Faun's instructions, time and memory. Instructions are the figure to follow: they hold still on a busy machine, where `just bench --noisy` measures without waiting for quiet.

## What is here

- [`suites`](suites) has a folder for each suite, and in it one for each program: a README saying what it does, one source per language, and the output all must print.
- [`languages.toml`](languages.toml) holds each language's build command, and [`playlists.toml`](playlists.toml) the playlists.
- [`lib`](lib) has Faun code that several programs use, such as the generator Goose's benchmarks draw their input from. Its [README](lib/README.md) says how a program uses it.
- [`METHODOLOGY.md`](METHODOLOGY.md) has the rules for programs, what each number counts, and how `just bench` waits for a quiet machine.
- [`site`](site) is the site, built by [Zola](https://www.getzola.org/). It keeps no copies: [`site_data.py`](site_data.py) gives it the numbers from `results`, the programs and READMEs from `suites`, and `METHODOLOGY.md`. `just serve` shows it, and GitHub Pages publishes it when any of them changes on main.

## Licenses

Each suite's programs are under the license in its folder, and `khash.h` under the MIT license it carries. `lib/rng` follows Goose's `rng.goose`, so it is under [Goose's license](suites/goose/LICENSE). The rest is under [this one](LICENSE).
