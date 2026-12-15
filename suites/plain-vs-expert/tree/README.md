# Tree

Builds a complete binary tree with a number at every node, and sums it eight times. It measures building and walking linked nodes.

The size is the tree's depth. `main.c` calls `malloc` for each node and frees the tree at the end, and `main.rs` uses `Box`. `expert.c` and `expert.rs` keep the nodes in one array reserved at its final size, each naming its children by index. Faun counts references. Zig allocates each node from its general allocator and frees the tree at the end.
