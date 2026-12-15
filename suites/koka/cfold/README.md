# Cfold

Builds a sum of 2^16 numbers, reassociates it so every sum leans to the right, folds the constants together, and works out the value before and after, n times over. It measures rebuilding a tree, most of it shared with the one before.

The size is the number of rounds; round i starts its numbers from i. `main.c` and `main.zig` count the references to each node by hand, `main.rs` uses `Rc`, and Go leaves the trees to the collector. Faun counts references, so a tree used for the last time is rebuilt where it lies.
