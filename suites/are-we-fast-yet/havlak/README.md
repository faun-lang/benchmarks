# Havlak

Are We Fast Yet's Havlak: Havlak's algorithm for finding the loops of a control flow graph, nested and irreducible ones among them, with a union-find. It runs on a small graph 1500 times, then on one of 5213 blocks. It measures walks over graphs, small sets and a hash map.

The size is how many times the large graph's loops are found again, which AWFY fixes at 50; its own size is the small graph's 1500, which does little but grow a list searched linearly. `main.c` and `main.go` follow AWFY's C++ with pointers, and `main.rs` keeps blocks, loops and nodes in vectors that name each other by index; the three write out AWFY's dictionary and its sets searched before each addition. Faun uses lists of records naming each other by index, a `Map` for the dictionary, and returns the finder changed from each step. Each search found again numbers its loops on from where the last one's ended, so that no two are the same expression.
