# Rbtree-ck

Inserts the keys from n down to 1 into a persistent red-black tree, each with a value that is true for every tenth key, keeping every fifth version of the tree, then counts the true values in the last. It measures a tree that stays shared: each insert builds the path it walks anew, while the versions kept hold on to the old paths.

The size is the number of keys. Every language shares nodes between versions. `main.c` and `main.zig` count the references to each node by hand and free a version that is not kept, `main.rs` uses `Rc`, and Go leaves it to the collector. Faun counts references, so a node held only by the newest tree is changed where it lies and one that a kept version also holds is copied. Goose keeps every node of every version in one array, linked by offsets, and frees none, so the paths that a version no longer kept held stay until the end.
