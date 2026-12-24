# Benchmarks

The same small programs, written plainly in each of several compiled languages and measured side by side: how long they take to run and to compile, how much memory they use, and how large they are. Faun's author runs it, which [the methodology](METHODOLOGY.md) says more about.

- **[The site](https://faun-lang.github.io/benchmarks/)** has the results, and every program's code.
- **[METHODOLOGY.md](METHODOLOGY.md)** says what is measured, how it is kept fair, and what the figures mean.
- **[STYLE.md](STYLE.md)** says how a program is written, and when it is changed.
- **[`results`](results)** has the samples behind them.

## Running

```console
$ nix develop
$ just test     # build every program and check what it prints
$ just bench    # measure, and add the run to results/
```

Both take names, to do less: programs, [patterns](patterns.toml), [origins](origins.toml) or [languages](languages.toml), as many as you like.

```console
$ just test n-body json       # two programs, in every language
$ just bench allocation       # every program that allocates a lot
$ just bench n-body koka go   # n-body and Koka's programs, in Go alone
```

This needs Linux on x86-64, whose counters `just bench` reads. It waits for the machine to be quiet, so it can be left running on one in use. It measures only what has changed since the last run, and can be stopped and started again. Measuring one language or program leaves the other results as they were. With `--afresh` it uses no earlier sample again, as after a change to the machine. When a source is edited its last results stay, marked as such on the site, until it is measured again.

To see the site, run `python3 site_data.py && zola --root site serve`.

To measure a newer compiler, update its flake input and measure its language: `nix flake update faun`, then `just bench faun`. To try one checked out beside this repo, enter the shell with `nix develop --override-input faun path:../faun`.

## Adding a program

A program is a folder in [`programs`](programs), and its name there is its name everywhere. [n-body](programs/n-body) is a simple one to copy. It holds:

- **`README.md`**, the program's specification. Its first paragraph is the summary the site shows.
- **A source for each language**, under the name [`languages.toml`](languages.toml) gives, such as `main.c`.
- **`expected.out`**, what every language must print at the `check` size.
- **`program.toml`**, with these fields:

| Field                    | What it is                                        |
| ------------------------ | ------------------------------------------------- |
| `origin`                 | where it comes from, in `origins.toml`            |
| `patterns`               | the work it does, in `patterns.toml`, main first  |
| `check`, `full`          | its sizes: tested, and timed                      |
| `input`                  | the file it reads, made by `inputs.py` or `fasta` |
| `file`                   | or one of its own files to read                   |
| `by_name`                | it opens its input itself, named by the argument  |

The size is the program's argument or, with `input`, the size of the file to make, which it reads from standard input.

Follow [STYLE.md](STYLE.md), then run `just test` and `just bench` with its name. One from somewhere new also needs an entry in [`origins.toml`](origins.toml), and its license in a folder in [`origins`](origins).

## Adding a language

Give it an entry in [`languages.toml`](languages.toml), whose header explains each field, put its compiler in the default shell of [`flake.nix`](flake.nix), and write its source for each program. Nothing else names a language.

## License

A program from elsewhere is under the license in its origin's folder. Everything else is under [this one](LICENSE).
