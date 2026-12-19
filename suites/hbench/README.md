# hbench

[hbench](https://github.com/hlangdev/hbench) is the benchmark suite of [H](https://github.com/hlangdev), a compiled language: synthetic programs written alike in H, C, Zig, Rust, D, V, Go, C# and Alien, each printing a checksum line, `RESULT=...`, that its harness holds every language to. Its single-threaded programs are here.

| Benchmark                    | What it stresses                          |
| ---------------------------- | ----------------------------------------- |
| [sieve](sieve)               | shifts and masks over a bit array         |
| [five-body](five-body)       | floats in a few records, a root per pair  |
| [matmul](matmul)             | a floating-point loop over large arrays   |
| [mandelbrot](mandelbrot)     | branchy floating-point loops, bits packed |
| [quicksort](quicksort)       | unpredictable branches, swaps in an array |
| [sha256](sha256)             | 32-bit rotations and additions            |
| [hashmap](hashmap)           | random reads and writes, linear probing   |
| [binary-trees](binary-trees) | allocating and freeing small nodes        |
| [json-parse](json-parse)     | scanning bytes, recursive descent         |
| [dijkstra](dijkstra)         | a binary heap, reads that jump around     |
| [fft](fft)                   | floating-point butterflies, bit reversal  |
| [raytrace](raytrace)         | floats in small records, branches on hits |
| [lz77](lz77)                 | comparing and copying bytes, a hash table |
| [blake3](blake3)             | 32-bit additions, rotations and xors      |
| [regex-nfa](regex-nfa)       | a small state machine stepped over bytes  |

C, Rust, Go and Zig are hbench's own programs, `benchmarks/NN_name/bench.c` and the others, at its commit `5dae7ac` of 2026-12-18. Faun's are this repo's, since hbench has no Faun, written plainly with the same algorithm, constants and output. What differs from hbench's own suite:

- A program takes its size as its argument, where hbench's have it compiled in. Each program's README names the size and hbench's value of it. The full sizes take from about half a second to a second in C, larger than hbench's but for five-body's and mandelbrot's.
- Go rounds each product added to another value with `float64(…)`, which keeps it from fusing the two into one instruction, as no other language does. Built for x86-64-v3, as every language here is, hbench's Go mandelbrot fused them and printed a different answer at 2048 points a side.
- Rust spells regex-nfa's `gen` as `r#gen`, since edition 2024 reserves the word.
- Rust, Go and Zig are laid out by rustfmt, gofmt and zig fmt, and each program's first two lines say what it does and where it comes from.
- Its multi-threaded programs, `16_mt_mandelbrot` to `20_mt_binary_trees`, are left out, since every program here runs on [one thread](../../METHODOLOGY.md#rules-for-programs). They split the work of mandelbrot, matmul, raytrace, blake3 and binary-trees among 16 workers.
- H, D, V, C# and Alien are left out, since this repo builds none of them. hbench's harness, its steady-state mode and its `hlbench` programs are not used.
- blake3 prints the chaining value hbench's program leaves at the root, which is not BLAKE3's digest of the bytes: hbench's test for the root compares the count of chunks after it has been halved, so it never passes. Every language keeps it as hbench wrote it, since the work is the same.

Several programs share much of their work with programs of other suites: five-body, hbench's `02_nbody`, and binary-trees are the benchmarks game's [n-body](../benchmarks-game/n-body) and [binary-trees](../benchmarks-game/binary-trees) with only their totals printed, five-body named apart from the game's, since the repo's examples name `n-body` alone, and [mandelbrot](../benchmarks-game/mandelbrot), [matmul](../plb2/matmul), [quicksort](../everyday/quicksort), [sieve](../are-we-fast-yet/sieve) and [sha256](../formats/sha256) differ from theirs in what they compute or how. They are kept, as hbench's own, so that its suite is here whole.

## License

hbench's programs are under its [BSD 3-Clause license](LICENSE), and so are the Faun programs that follow them.
