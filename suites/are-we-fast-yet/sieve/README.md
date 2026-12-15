# Sieve

Counts the primes up to 5000 with the sieve of Eratosthenes, in a fresh array of 5000 flags, and checks that there are 669. It measures a tight loop of reads and writes to an array of booleans, from Are We Fast Yet's [Sieve](https://github.com/smarr/are-we-fast-yet/blob/master/benchmarks/C%2B%2B/src/sieve.h).

The size is how many times it runs, AWFY's inner iterations; the program prints `ok` and the sum of the counts. `main.c` keeps the flags on the stack, `main.rs` in an array and `main.go` in a fixed-size array, each set to true afresh in each run. `main.zig` keeps the flags in an array on the stack, as C does. Faun builds the flags with `List.repeat` and crosses them out with `put`, which writes a list nothing else holds where it lies. Goose keeps the flags in a fixed array, set to true afresh in each run.
