# Msort

A hundred times, makes a linked list of random numbers, from the round's number as its seed, and sorts it with Haskell's merge sort, which splits the list into runs that rise and merges them in pairs until one is left. It measures building and giving up list cells, which Koka's fully in-place version reuses where they lie.

The size is how many numbers. `main.c`, `main.rs`, `main.go` and `main.zig` copy the numbers into runs of new nodes, a `malloc`, a `Box`, a Go allocation or one from Zig's allocator each, and merge them by relinking the nodes, keeping the runs in a linked list in C, a vector in Rust and Go, and a `std.ArrayList` in Zig. Faun's lists are buffers: each run and each merge is a list appended to, and Faun counts references. Goose makes each list in an array of its own, copies the numbers into nodes in another, linked by offsets, merges them by relinking, keeps the runs in an array merged in place pass by pass, and lets the arrays go after each sort.
