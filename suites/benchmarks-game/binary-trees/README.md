# Binary trees

Builds perfect binary trees of many depths, counts their nodes and frees them, while one large tree stays alive throughout. It measures allocation: every node is made on the heap or in an arena, the leaves included.

The size is the depth of the largest tree. C calls `malloc` and `free` for each node, Rust takes them from an arena of the `typed_arena` crate, a new one for each tree, as the game's does, Go leaves it to the garbage collector, Zig takes each from its default allocator for a release build, `std.heap.smp_allocator`, and frees it, and Faun counts references.
