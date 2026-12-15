# Bintrees

The benchmarks game's binary trees as Goose measures it: builds, counts and drops many trees of each depth, while one large tree stays alive. It measures allocation. [binary-trees](../../benchmarks-game/binary-trees) is the same program with the game's own output.

The size is the depth of the largest tree. `main.c` calls `malloc` and `free` for each node, and `main.rs` uses `Box`. `expert.c` and `expert.rs` build each tree in an array that the next one uses again. Zig allocates and frees each node from its general allocator.
