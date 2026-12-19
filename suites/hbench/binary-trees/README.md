# Binary trees

Builds perfect binary trees of each depth from 4 up to n, by twos, many times over, and counts their nodes, while one long-lived tree stays alive. It measures allocating and freeing small nodes. hbench's is the benchmarks game's [binary-trees](../../benchmarks-game/binary-trees), printing only the totals.

The size is the depth of the largest tree; hbench's is 16. C calls `malloc` and `free` for each node, Rust uses `Box`, Go leaves it to the garbage collector, and Zig allocates each from `std.heap.smp_allocator` and frees it. Faun's tree is a sum type, `[Empty, Node(Tree, Tree)]`, and reference counting frees what C frees by hand. Every tree of a depth is the same, as hbench's rounds are, and Faun's compiler counts the trees without building them, so its time is marked †, as on the benchmarks game's.
