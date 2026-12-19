# Rbtree

Inserts the keys from n - 1 down to 0 into a red-black tree, each with a value that is true for every tenth key, then counts the true values. It measures inserting into a balanced tree: walking down, building or changing nodes, and rebalancing on the way back.

The size is the number of keys. `main.c`, `main.go` and `main.zig` change one tree in place, as _Introduction to Algorithms_ does, with a parent pointer in each node and an allocation for each new one. Zig frees the tree at the end, where C leaves its nodes to the program's exit. `main.rs` and `main.fn` follow Koka's functional tree, which builds each insert's path anew: Rust moves the boxes out of the old path and allocates new ones, and Faun counts references, so a node held only by the old tree is changed where it lies. `main.goose` follows the C too, its nodes in one array, linked by offsets, with the first node the sentinel that every leaf names.
