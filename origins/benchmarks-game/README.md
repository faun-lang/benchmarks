# Benchmarks game

Programs from [the Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/): its own C, Rust and Go, and this repo's Zig, Goose and Faun, which the game does not have.

| Program          | What it stresses                      |
| ---------------- | ------------------------------------- |
| [binary-trees]   | trees made and freed a node at a time |
| [fannkuch-redux] | a small array, permuted and flipped   |
| [fasta]          | a random generator, and writing bytes |
| [k-nucleotide]   | hash maps keyed by packed bases       |
| [mandelbrot]     | float arithmetic in an early-out loop |
| [n-body]         | float arithmetic on a few records     |
| [spectral-norm]  | float arithmetic over lists           |

The game keeps several programs for each language, numbered. Each here is the one closest to this repo's rules, one thread with no intrinsics or `unsafe`, and keeps the game's header, which names who wrote it.:

| Program        | C   | Rust | Go  |
| -------------- | --- | ---- | --- |
| binary-trees   | #1  | #1   | #1  |
| fannkuch-redux | #1  | #2   | #8  |
| fasta          | #8  | #1   | #8  |
| k-nucleotide   | #1  | #1   | #8  |
| mandelbrot     | #8  | #1   | #8  |
| n-body         | #1  | #1   | #1  |
| spectral-norm  | #8  | #3   | #8  |

What differs from the game:

- Faun, which the game does not have, is this repo's own, each program following the game's rules.
- Zig, which the game does not have either, is this repo's own too. Each program follows the game's C program above, as far as Zig allows, with Zig's standard hash map in k-nucleotide. Each names in its header whose program it follows.
- Goose, which the game does not have either, is this repo's own, each program following the game's rules.

- One thread, as everywhere here. Rust's binary-trees, fannkuch-redux, k-nucleotide, mandelbrot and spectral-norm do in turn the work the game's hand to threads, and spectral-norm drops the `unsafe` that shared it out and an `#[inline(never)]`. k-nucleotide's C keeps the game's OpenMP pragmas, which do nothing, since it is built without OpenMP.
- Rust is built for the 2024 edition, so fasta's `try!` is `?` and its `gen` is `r#gen`.
- Rust, Go and Zig are laid out by `rustfmt`, `gofmt` and `zig fmt`, as CI checks. C is as the game has it.
- k-nucleotide reads the output of [fasta](../../programs/fasta)'s C. The game's C uses klib's `khash.h`, with a cheap hash function of its own; here it has a hash table of its own instead, open addressing with linear probing by the same hash function, so that the program is one file. Rust keys its map by byte vectors and Go by strings, as those two of the game's do, where Zig and Faun pack the bases into a 64-bit word.
- binary-trees' Rust puts each node in a `Box`, where the game's takes them from the `typed_arena` crate, so that it needs no crate.
- pidigits is left out: it measures a big-integer library, GMP in C, rather than the language, and no program here depends on a library from outside the language.

## License

The game's programs, and those that follow them, are under its [revised BSD license](LICENSE).

[binary-trees]: ../../programs/binary-trees
[fannkuch-redux]: ../../programs/fannkuch-redux
[fasta]: ../../programs/fasta
[k-nucleotide]: ../../programs/k-nucleotide
[mandelbrot]: ../../programs/mandelbrot
[n-body]: ../../programs/n-body
[spectral-norm]: ../../programs/spectral-norm
