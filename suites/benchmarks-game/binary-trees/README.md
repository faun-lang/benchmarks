# Binary trees

Builds perfect binary trees of many depths, counts their nodes and frees them, while one large tree stays alive throughout. It measures allocation: every node is made on the heap, the leaves included.

The size is the depth of the largest tree. C calls `malloc` and `free` for each node, Rust uses `Box`, Go leaves it to the garbage collector, and Faun counts references.
