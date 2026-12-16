# Benchmarks

Benchmarks of compiled languages: the same programs in each language of [`languages.toml`](languages.toml), each measured: how long it takes to run and to compile, how much memory, and how large it is.

[METHODOLOGY.md](METHODOLOGY.md) says how the comparison is kept fair: programs taken from elsewhere stay as their authors wrote them, and every language does the same work by the same algorithm, on one thread, on a quiet machine.

[The site](https://faun-lang.github.io/benchmarks/) has every suite's measurements, and each program's code. [RESULTS.md](RESULTS.md) has the numbers as tables, and [`results`](results) every published run's samples.

Every language is compiled ahead of time to a native program, so the times are of each language and its compiler doing the work, starting up included. A program uses a library only where that language's people would, a common one such as GMP for big integers, and its README names it. [METHODOLOGY.md](METHODOLOGY.md) says why, and what is measured.

## Suites

Each folder in [`suites`](suites) holds programs from one source, and its README says where they come from and how they differ from it. Its `suite.toml` links to that source.

Every program also has a focus, one of those in [`focus.toml`](focus.toml), for what it mostly spends its time on, such as numbers in loops or many small values. The site can group the programs by focus as well as by suite.

A program is named `suite/program` everywhere: in the results, in `just test` and `just bench`, and on the site. Each suite counts the same in the figures across suites, however many programs it has: a suite's figure is the geometric mean of its programs, or of its topics' means where it has topics, and the overall figure is the mean of the suites'.

[`playlists.toml`](playlists.toml) gathers programs from several suites by their tags, such as those that allocate or that work on floats. A playlist is a view, measured as the suites are, with a page on the site.

## Adding a program

1. Make a folder in a suite with a `README.md`, whose first paragraph is the program's summary, and a source for each language, named as its `source` in [`languages.toml`](languages.toml). [`METHODOLOGY.md`](METHODOLOGY.md#rules-for-programs) has the rules they follow.
2. Add it to the suite's `suite.toml` with its sizes, tags and focus, and in `everyday` its topic. A size is the program's argument, or, with `input`, that of the file made for it to read: `fasta` by [fasta](suites/benchmarks-game/fasta)'s C and the rest by [`inputs.py`](inputs.py). `file` is one of the program's own files to read; a program reads it on standard input, or, with `by_name`, opens it itself, its name being the argument. One with no sizes takes `args`, or nothing, and is measured but left out of the means, since it does no work. A program is in every language of its suite but those its `without` names, and its README says why it leaves each out.
3. Put what it should print at its `check` size in `expected.out`, and run `just test suite/program`. `full` is the size measured, and `quick` a smaller one that faun-lang/faun's compiler history runs at.
4. Run `just bench suite/program`, which measures only what is new or changed.

A new suite is a folder with a `suite.toml` (its name, description, `upstream` where its code comes from and `website` where the project has one, license file, its place among the suites, and its programs), a README and its license. A suite's languages are those its programs are written in, in the order of [`languages.toml`](languages.toml), which has every language and how each is built.

## Tuned versions

A program's source for a language, such as `main.c`, is its plain version: what a competent user would write, with no intrinsics, hand-tuning or custom allocators, and the only version in the figures across programs. Beside it a program may have any number of tuned versions, `tuned.c`, `tuned2.c` or `tunedsimd.c`, that print the same output by the same algorithm and may do anything else to be fast. Each is checked and measured as a language of its own, `c-tuned` or `c-tuned2`, so `just bench c-tuned` measures every tuned C. [METHODOLOGY.md](METHODOLOGY.md#plain-and-tuned-versions) has the rules. Faster programs are welcome as tuned versions.

## Adding a language

1. Add an entry to [`languages.toml`](languages.toml): its name, the file a program is written in, how a comment starts, how to build a program and how to ask its compiler's version. The file's header says what each field means, and which are optional, such as a tree-sitter grammar to colour its code on the site.
2. Put its compiler in the flake's default shell, from nixpkgs or from a flake input of its own, and a grammar, if it has one, in the flake's `grammars`.
3. Write a source for each program it is to be measured on, beside the others' in the program's folder, as [Adding a program](#adding-a-program) says. A suite has the language once any of its programs does.

Nothing else names a language.

## Running

```console
$ nix develop
$ just test [NAME...]    # build every program and check what it prints
$ just bench [NAME...]   # measure at full size, add the run to results/, and write RESULTS.md
```

A name is a program (`goose-bench/tree`, or `tree` where only one suite has it), a suite (`koka`), a playlist (`allocation`) or a language (`faun`). Programs, suites and playlists add up, as languages do, and each narrows the other: `just test n-body faun` checks Faun's n-body, and `just bench faun` measures Faun's programs. An unknown name is refused with the names near it.

`just bench` waits for a quiet machine, so it can be left running on one in use: see [Methodology](METHODOLOGY.md#quiet). It uses again every sample whose program, compiler, size and machine are unchanged, so it measures only what is new, and goes on from where it stopped if it is interrupted. Each run is a file in `results`, and the report and the site show each program's newest measures in each language, so a run of one suite or language leaves the others as they were. `just format` formats the code and docs, as CI and the pre-commit hook check.

To measure a new compiler, move its flake input, or nixpkgs for the compilers that come from it, and measure its language: `nix flake update faun`, then `just bench faun`. Each file in `results` names every compiler's version. To try a compiler checked out beside this repo, use it in place of the input for one shell: `nix develop --override-input faun path:../faun`.

`python3 site_data.py && zola --root site serve` shows the site.

## What is here

- [`suites`](suites) has a folder for each suite, and in it one for each program: a README saying what it does, one source per language, and the output all must print.
- [`languages.toml`](languages.toml) holds each language's build command, [`playlists.toml`](playlists.toml) the playlists, and [`focus.toml`](focus.toml) the focuses.
- [`lib`](lib) has code that several programs use, such as the generator Goose's benchmarks draw their input from. Its [README](lib/README.md) says how a program uses it.
- [`METHODOLOGY.md`](METHODOLOGY.md) has the rules for programs, what each number counts, and how `just bench` waits for a quiet machine.
- [`FAQ.md`](FAQ.md) answers a reader's first questions in a few lines each, linking to the methodology.
- [`site`](site) is the site, built by [Zola](https://www.getzola.org/). It keeps no copies: [`site_data.py`](site_data.py) gives it the numbers from `results`, the programs and READMEs from `suites`, and `METHODOLOGY.md` and `FAQ.md`. GitHub Pages publishes it when any of them changes on main.

## Licenses

Each suite's programs are under the license in its folder, and `khash.h` under the MIT license it carries. `lib/rng` follows Goose's `rng.goose`, so it is under [Goose's license](suites/goose-bench/LICENSE). The rest is under [this one](LICENSE).
