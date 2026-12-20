# Fasta

Writes three DNA records sixty bases to a line: the first repeats a fixed sequence, and the other two draw bases at given frequencies from a linear congruential generator. It measures writing output a byte at a time and a small floating-point lookup per byte. After the benchmarks game's [fasta](https://benchmarksgame-team.pages.debian.net/benchmarksgame/description/fasta.html).

The argument is `n`. The program prints `>ONE Homo sapiens alu` and `2n` bases repeating the ALU sequence, `>TWO IUB ambiguity codes` and `3n` bases drawn from the IUB table of fifteen, and `>THREE Homo sapiens frequency` and `5n` bases drawn from the human table of four, each record sixty bases to a line with a shorter last line where the count runs out. To draw a base, the seed, which starts at 42 and carries on from one record to the next, becomes `(seed * 3877 + 29573) % 139968`, and the fraction `seed / 139968` in double precision has each base's probability subtracted from it in turn, picking the first base that takes it below zero, or the last. Its output is the input of [k-nucleotide](../k-nucleotide).

C, C++, Rust, Go and Zig write through a buffered writer a byte at a time, and Goose into a buffer of its own that it writes out every 64 KiB. Faun builds each record as a list of bytes, then writes it at once.
