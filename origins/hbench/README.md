# hbench

[hbench](https://github.com/hlangdev/hbench) is the benchmark suite of [H](https://github.com/hlangdev), a compiled language: synthetic programs written alike in H, C, Zig, Rust, D, V, Go, C# and Alien, each printing a checksum line, `RESULT=...`, that its harness holds every language to. Its single-threaded programs are here.

| Benchmark                    | What it stresses                          |
| ---------------------------- | ----------------------------------------- |
| [sieve]                      | shifts and masks over a bit array         |
| [quicksort][quicksort-array] | unpredictable branches, swaps in an array |
| [sha256]                     | 32-bit rotations and additions            |
| [hashmap]                    | random reads and writes, linear probing   |
| [json-parse]                 | scanning bytes, recursive descent         |
| [dijkstra]                   | a binary heap, reads that jump around     |
| [fft]                        | floating-point butterflies, bit reversal  |
| [raytrace]                   | floats in small records, branches on hits |
| [lz77]                       | comparing and copying bytes, a hash table |
| [blake3]                     | 32-bit additions, rotations and xors      |
| [regex-nfa]                  | a small state machine stepped over bytes  |

C, Rust, Go and Zig are hbench's own programs, `benchmarks/NN_name/bench.c` and the others, at its commit `5dae7ac` of 2026-12-18. Faun's are this repo's, since hbench has no Faun, written plainly with the same algorithm, constants and output. What differs from hbench's own suite:

- A program takes its size as its argument, where hbench's have it compiled in. Each program's README names the size and hbench's value of it. The full sizes take from about half a second to a second in C, larger than hbench's.
- Go rounds each product added to another value with `float64(…)`, which keeps it from fusing the two into one instruction, as no other language does.
- Rust spells regex-nfa's `gen` as `r#gen`, since edition 2024 reserves the word.
- Rust, Go and Zig are laid out by rustfmt, gofmt and zig fmt, and each program's first two lines say what it does and where it comes from.
- Its multi-threaded programs, `16_mt_mandelbrot` to `20_mt_binary_trees`, are left out, since every program here runs on [one thread](../../METHODOLOGY.md#rules-for-programs). They split the work of mandelbrot, matmul, raytrace, blake3 and binary-trees among 16 workers.
- H, D, V, C# and Alien are left out, since this repo builds none of them. hbench's harness, its steady-state mode and its `hlbench` programs are not used.
- blake3 prints the chaining value hbench's program leaves at the root, which is not BLAKE3's digest of the bytes: hbench's test for the root compares the count of chunks after it has been halved, so it never passes. Every language keeps it as hbench wrote it, since the work is the same.

hbench's n-body, binary-trees, mandelbrot and matmul are left out, since the benchmarks game's [n-body](../../programs/n-body), [binary-trees](../../programs/binary-trees) and [mandelbrot](../../programs/mandelbrot) and plb2's [matmul](../../programs/matmul) do the same work. Its [quicksort](../../programs/quicksort-array) sorts an array in place, where [everyday's](../../programs/quicksort) builds new lists, and its [sieve](../../programs/sieve) packs its flags into bits, where Are We Fast Yet's, now left out, kept a byte for each.

## License

hbench's programs are under its [BSD 3-Clause license](LICENSE), and so are the Faun programs that follow them.

[sieve]: ../../programs/sieve
[quicksort-array]: ../../programs/quicksort-array
[sha256]: ../../programs/sha256
[hashmap]: ../../programs/hashmap
[json-parse]: ../../programs/json-parse
[dijkstra]: ../../programs/dijkstra
[fft]: ../../programs/fft
[raytrace]: ../../programs/raytrace
[lz77]: ../../programs/lz77
[blake3]: ../../programs/blake3
[regex-nfa]: ../../programs/regex-nfa
