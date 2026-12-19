# Quicksort

Sorts n random 64-bit numbers in place by an iterative quicksort with Hoare's partition around the median of the first, middle and last, and insertion sort for the shortest ranges, then checks the order and prints the smallest, the middle and the largest. It measures branches that cannot be predicted and swaps in an array. [The everyday quicksort](../../everyday/quicksort) sorts numbers it reads, and [Koka's](../../koka/qsort) builds new lists.

The size is n; hbench's is 2,000,000. The numbers are SplitMix64's. C, Rust, Go and Zig keep the ranges still to sort on a stack of 128 entries. Faun sorts a list in place with `swap` and `set`, keeps the ranges as a list of records it pushes onto and pops from its end, and works out each number from its index rather than carrying the generator's state along.
