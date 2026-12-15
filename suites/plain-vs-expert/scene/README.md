# Scene

Builds a tree of nodes that each turn and shift what is under them, then for 16 frames moves a seventh of the nodes and works out anew where every node is. It measures changing a tree in place.

The size is the tree's depth. `main.c` and `main.rs` allocate each node and its list of children. `expert.c` and `expert.rs` keep the nodes in one array, each naming up to four children by index. Faun builds the tree again for each frame. Zig allocates each node and its list of children, as `main.c` does.
