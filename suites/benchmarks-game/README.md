# Benchmarks game

Programs from [the Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/), with its C programs, beside Rust, Go and Faun written as the rest of this repo is.

| Program                          | What it stresses                      |
| -------------------------------- | ------------------------------------- |
| [binary-trees](binary-trees)     | trees made and freed a node at a time |
| [fannkuch-redux](fannkuch-redux) | a small array, permuted and flipped   |
| [k-nucleotide](k-nucleotide)     | hash maps keyed by packed bases       |
| [n-body](n-body)                 | float arithmetic on a few records     |
| [spectral-norm](spectral-norm)   | float arithmetic over lists           |

What differs from the game:

- One thread, as everywhere here, where many of the game's programs use every core.
- k-nucleotide reads the output of the game's own fasta, which [`tools/fasta.c`](../../tools/fasta.c) is. Its C uses klib's `khash.h` and brings its own cheap hash function, where Rust, Go and Faun use their default.

These paths stay as they are: Faun's own repo reads `benchmarks-game/<name>/main.fn` and `main.c` from here for its ratchet.

## License

The game's programs, and those that follow them, are under its [revised BSD license](LICENSE). `khash.h` is under the MIT license it carries.
