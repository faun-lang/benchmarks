# Calc

Writes small arithmetic expressions, damages a quarter of them, and parses each into a tree and works it out, counting the errors of each kind. It measures many short-lived trees, and leaving a parser early. [calculator](../../examples/calculator) works its sums out without building trees.

The size is how many expressions. `main.c` and `main.rs` allocate each node and free the tree after each expression. `expert.c` and `expert.rs` build each tree in an array the next uses again. An error is a `Result` in Rust and Faun, and a code in C.
