# Binary trees

Builds perfect binary trees of many depths, counts their nodes and frees them, while one large tree stays alive throughout. It measures allocation: every node is made on the heap or in an arena, the leaves included.

The size is the depth of the largest tree. C calls `malloc` and `free` for each node, Rust puts each in a `Box` and drops it, where the game's takes them from an arena of the `typed_arena` crate, Go leaves it to the garbage collector, Zig takes each from its default allocator for a release build, `std.heap.smp_allocator`, and frees it, Faun counts references, and Goose builds each tree in a grow-only array of its own, a node to a push, linked by 4-byte offsets, which is freed all at once when the function that owns it returns, as an arena is.
