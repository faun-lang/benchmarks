# Benchmarks game

Programs from [the Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/): its own C, Rust and Go, beside Faun.

| Program                          | What it stresses                      |
| -------------------------------- | ------------------------------------- |
| [binary-trees](binary-trees)     | trees made and freed a node at a time |
| [fannkuch-redux](fannkuch-redux) | a small array, permuted and flipped   |
| [fasta](fasta)                   | a random generator, and writing bytes |
| [k-nucleotide](k-nucleotide)     | hash maps keyed by packed bases       |
| [mandelbrot](mandelbrot)         | float arithmetic in an early-out loop |
| [n-body](n-body)                 | float arithmetic on a few records     |
| [pidigits](pidigits)             | integers thousands of digits long     |
| [spectral-norm](spectral-norm)   | float arithmetic over lists           |

The game keeps several programs for each language, numbered. Each here is the one closest to this repo's rules, one thread with no intrinsics or `unsafe`, and keeps the game's header, which names who wrote it. Where it uses a library, so does the program here, as [METHODOLOGY.md](../../METHODOLOGY.md#libraries) allows:

| Program        | C  | Rust | Go |
| -------------- | -- | ---- | -- |
| binary-trees   | #1 | #1   | #1 |
| fannkuch-redux | #1 | #2   | #8 |
| fasta          | #8 | #1   | #8 |
| k-nucleotide   | #1 | #1   | #8 |
| mandelbrot     | #8 | #1   | #8 |
| n-body         | #1 | #1   | #1 |
| pidigits       | #1 | #4   | #7 |
| spectral-norm  | #8 | #3   | #8 |

What differs from the game:

- One thread, as everywhere here. Rust's binary-trees, fannkuch-redux, k-nucleotide, mandelbrot and spectral-norm do in turn the work the game's hand to threads, and spectral-norm drops the `unsafe` that shared it out and an `#[inline(never)]`. k-nucleotide's C keeps the game's OpenMP pragmas, which do nothing, since it is built without OpenMP.
- Rust is built for the 2024 edition, so fasta's `try!` is `?` and its `gen` is `r#gen`.
- Rust and Go are laid out by `rustfmt` and `gofmt`, as `just check` asks. C is as the game has it.
- Every program exits with code 2 when the size is missing or malformed, as everywhere here, where the game's fall back to a default, read it as 0, or crash. C does it by two lines at the top of `main`, and otherwise reads the size as the game's does.
- k-nucleotide reads the output of [fasta](fasta)'s C. Its C uses klib's `khash.h` with a cheap hash function of its own, as the game's does. Rust keys its map by byte vectors and Go by strings, as those two of the game's do, where Faun packs the bases into a 64-bit word.
- Libraries come from the flake: GMP from nixpkgs, linked by pidigits' `link` in [`suite.toml`](suite.toml), and Rust's crates from each program's `Cargo.lock`, which Cargo builds without the network. binary-trees' Rust uses `typed_arena`, and pidigits' Rust `rug` for GMP, its integers alone. A Rust program's compile time includes building its crates, as a fresh `cargo build` does.
- pidigits' C fills out a last line shorter than ten digits, which the game's leaves out, as the game's rules ask and every other language does.

These paths stay as they are: Faun's own repo reads `suites/benchmarks-game/<name>/main.fn` and `main.c` from here for its ratchet.

## License

The game's programs, and those that follow them, are under its [revised BSD license](LICENSE). `khash.h` is under the MIT license it carries.
