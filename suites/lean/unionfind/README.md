# Unionfind

Makes n nodes, joins each with the one 50000, 10000, 5000 and 1000 after it in four passes, using union by rank and path compression, and counts the nodes that are not their own root. It measures reads and writes at scattered places in one large array, from Lean 4's [unionfind_clean.lean](https://github.com/leanprover/lean4/blob/master/tests/bench/unionfind_clean.lean).

The size is the number of nodes, and the program prints what Lean's does, `ok` and the count. It must be over 50000 for the first pass to join anything. `main.c` reserves an array of n entries and `main.rs` and `main.go` a vector or slice of that capacity, each pushed to once for each node. Faun appends to a list n times, and threads it through each find, which writes the list where it lies with `put`.
