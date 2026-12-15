# Sexp

Writes a text of nested lists of symbols and numbers, parses it into trees, and walks them four times. It measures parsing into a tree whose nodes hold text and lists of any length.

The size is how many lists are at the top. `main.c` and `main.rs` allocate each node and copy each symbol. `expert.c` and `expert.rs` keep the nodes in one array, their symbols being parts of the text. Zig allocates each node and copies each symbol, as `main.c` does.
