# Deriv

Differentiates x^x n times, simplifying sums, products and powers as each is built, and counts the leaves of each derivative. It measures building many small trees that share their parts, and walking them.

The size is the number of derivatives; each has about eight times the leaves of the last. `main.c` allocates each node and, as upstream's C++ does, frees nothing, `main.zig` takes each from an arena freed only when the program ends, `main.rs` shares nodes through `Rc`, and Go leaves them to the collector. Faun counts references. Goose keeps every node in one array, nodes naming their parts by their places in it, and, as C, frees nothing.
