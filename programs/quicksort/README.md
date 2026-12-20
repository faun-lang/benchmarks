# Quicksort

Sorts random 64-bit numbers in place by the quicksort everyone writes: Hoare's partition around the middle number, then each part sorted by a recursive call. It measures branches that cannot be predicted and swaps in an array. After hbench's [quicksort](https://github.com/hlangdev/hbench/tree/5dae7ac/benchmarks/05_quicksort).

The argument is the count n. The numbers are the first n of Knuth's MMIX generator, `x = x * 6364136223846793005 + 1442695040888963407` from zero, wrapping. The program checks the order and prints the smallest number, the one at index n / 2 and the largest, or `not sorted`.

C, C++, Rust, Go, Zig and Goose sort an array, recursing on its two parts as slices, C++'s a `std::span`. Faun's list is changed in place by `swap`, since nothing else holds it, and its sort passes the bounds of a range rather than a slice.
