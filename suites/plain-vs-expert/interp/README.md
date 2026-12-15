# Interp

Builds an arithmetic expression as a tree of numbers, sums, products and negations, and evaluates it eight times. It measures a tree whose nodes are of different kinds.

The size is the tree's depth. `main.c` and `main.rs` allocate each node. `expert.c` and `expert.rs` keep the nodes in one array, each naming its operands by index. Zig allocates each node, a tagged union of four kinds.
