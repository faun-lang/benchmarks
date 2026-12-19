# Permute

Walks every permutation of the numbers 0 to 6 by recursion, swapping two numbers into place before each call and back after it, and keeps a count of calls and a checksum of each permutation's first number. It measures recursive calls and small array swaps, from Are We Fast Yet's [Permute](https://github.com/smarr/are-we-fast-yet/blob/master/benchmarks/C%2B%2B/src/permute.h).

The size is how many times it runs, AWFY's inner iterations; the program prints `ok` and the sum of the checksums. `main.c` allocates the seven numbers for each run and frees them after, as AWFY's C++ does; `main.rs` and `main.go` make a new vector or slice. `main.zig` allocates the seven numbers for each run from its general allocator and frees them after, as C does. Faun threads a record of the numbers, the count and the checksum through the calls, and swaps with `get` and `put`, which write the list where it lies. Goose keeps the seven numbers in a fixed array in a record passed down the recursion.
