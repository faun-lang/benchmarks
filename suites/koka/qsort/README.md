# Qsort

A hundred times, makes a linked list of random numbers, from the round's number as its seed, and sorts it with quicksort, which splits the list around its first number and sorts both parts. It measures building and giving up list cells, which Koka's fully in-place version reuses where they lie. [quicksort](../../everyday/quicksort) sorts numbers it reads, in place in C, Rust and Go.

The size is how many numbers. `main.c`, `main.rs`, `main.go` and `main.zig` make the list with a `malloc`, a `Box`, a Go allocation or one from Zig's allocator for each node, and sort it by relinking its nodes. Faun splits a list with `partition` into two new ones, and counts references. Goose makes each list in an array of its own, its nodes linked by offsets, sorts it by relinking them, and lets the whole array go after the sort.

Lean's benchmarks have a quicksort too, `tests/bench/qsort`, which sorts arrays in place and prints only their sizes, so this one is kept in its place.
