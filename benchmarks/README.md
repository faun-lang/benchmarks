# Benchmarks

Programs measured as the [examples](../examples) are, which the site does not show: a collection to test Faun against. [RESULTS.md](RESULTS.md) has the numbers as tables, and [`results`](results) every published run's samples. [METHODOLOGY.md](../METHODOLOGY.md) says what each number counts.

## Goose's benchmarks

[Goose](https://github.com/aardappel/goose) is a language with no heap, in which every value is built where it will stay. Its [benchmarks](https://github.com/aardappel/goose/blob/master/bench/results.md) show what that is worth against C++ and Rust, so they are what to hold Faun's own building of values in place to.

| Benchmark              | What it builds                           |
| ---------------------- | ---------------------------------------- |
| [sum](sum)             | a list of numbers: the control           |
| [push](push)           | a list of records, one at a time         |
| [strlist](strlist)     | a list of strings                        |
| [records](records)     | a list of values of different sizes      |
| [tree](tree)           | a binary tree                            |
| [interp](interp)       | a tree whose nodes are of four kinds     |
| [graph](graph)         | many small lists growing at once         |
| [words](words)         | a hash map with strings for keys         |
| [particles](particles) | records of floats, changed 200 times     |
| [sexp](sexp)           | trees parsed from text                   |
| [scene](scene)         | a tree changed in place                  |
| [calc](calc)           | many short-lived trees, a quarter failed |
| [bintrees](bintrees)   | the benchmarks game's binary trees       |
| [respond](respond)     | a record of strings and lists, as JSON   |
| [blur](blur)           | an image, sixteen times                  |

Each is in up to six rows:

- `main.goose` is Goose's own program, with the `rng.goose` it imports.
- `main.c` and `main.rs` are written as one first would: an allocation for each node and each string. They stand for Goose's idiomatic C++ and Rust.
- `expert.c` and `expert.rs` are written by someone who knows how the machine will run them: an arena of nodes naming each other by index, strings that are parts of the input, storage reserved at its final size. They stand for Goose's expert C++ and its Rust arenas. The tables call them `C+` and `Rust+`.
- `main.fn` is Faun written plainly.

What differs from Goose's own suite:

- A program takes its size as an argument. Goose's has it compiled in, so `main.goose` is built again for each size.
- C stands in for C++, and there is no Go.
- The sizes are Goose's small and medium ones.
- `calc` leaves out the count of nodes built, which a parser that returns early does not keep, and `sexp` the length of an error that never happens.
- `words` is measured against Goose's program that uses its standard dictionary, not the one with a table written by hand.
- `lru` is left out. It is a cache whose entries are unlinked and linked again where they lie, and a cache in Faun, which has no links to change, would be another program.

## Adding a benchmark

1. Make a folder here with a `README.md` and a `main.fn`, and the program in whichever other rows of [`benchmarks.toml`](../benchmarks.toml) it has.
2. Add it to `benchmarks.toml` with its sizes.
3. Put what it should print at its `check` size in `expected.out`, and run `just test --only NAME`.
4. Run `just benchmarks`, which measures only what is new or changed.

A program the site should show goes in [`examples`](../examples) and `examples.toml` instead, in all four languages.

## Measuring a new compiler

`just update-faun`, then `nix develop -c just benchmarks`, which keeps the results before beside the new ones. `just compare` then shows what changed in Faun's instructions, time and memory. Instructions are the figure to follow: they hold still on a busy machine, where `just benchmarks --noisy` measures without waiting for quiet.

## License

Goose's programs, and the C and Rust that follow its C++ and Rust, are under its [Apache license](../LICENSE-goose). Each says in its first lines which of Goose's files it follows and how it was changed.
