# Tmap

Builds a balanced binary tree of the numbers from 1 to the size, then a thousand times maps it to a new tree with the round's number added to each number and sums the new tree. It measures building a tree from one that stays shared, so nothing can be reused in place.

The size is how many numbers. `main.c` calls `malloc` for each node and frees each copy as it sums it, `main.zig` does the same with Zig's allocator, `main.rs` uses `Box` and `main.go` the garbage collector. Faun counts references. Koka's C with pointer reversal, `tmap-fip.c`, was slower than this plain C, so it is not kept as `expert.c`. Goose builds each copy in an array of its own, its nodes linked by offsets, and lets the whole copy go once it is summed.
