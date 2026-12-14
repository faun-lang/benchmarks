# Benchmarks game

Programs from [the Computer Language Benchmarks Game](https://benchmarksgame-team.pages.debian.net/benchmarksgame/), with its C programs, beside Rust, Go and Faun written as the rest of this repo is.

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

What differs from the game:

- One thread, as everywhere here, where many of the game's programs use every core.
- k-nucleotide reads the output of [fasta](fasta)'s C, which is the game's. Its C uses klib's `khash.h` and brings its own cheap hash function, where Rust, Go and Faun use their default.
- pidigits' C writes its own big integers, as Rust's does, where the game's uses GMP.

These paths stay as they are: Faun's own repo reads `suites/benchmarks-game/<name>/main.fn` and `main.c` from here for its ratchet.

## License

The game's programs, and those that follow them, are under its [revised BSD license](LICENSE). `khash.h` is under the MIT license it carries.
