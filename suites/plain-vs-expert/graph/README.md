# Graph

Adds eight edges for each vertex to a graph, one at a time, then searches it breadth first from four vertices, adding up how far every vertex reached is. It measures growing many small lists at once.

The size is how many vertices. `main.c` and `main.rs` keep a growing array of edges for each vertex, as Faun keeps a list. `expert.c` and `expert.rs` count each vertex's edges first, and then fill one array of them all. Zig keeps a growing list for each vertex, as `main.c` does.
