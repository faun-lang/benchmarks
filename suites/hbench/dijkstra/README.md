# Dijkstra

Finds the shortest paths from three sources through a random directed graph of n nodes and six edges each, by Dijkstra's algorithm with a binary min-heap that may hold a node more than once, and prints the sum and the largest of the distances. It measures a heap and reads that jump around arrays that outgrow the caches. [shortest-path](../../everyday/shortest-path) searches a grid breadth first.

The size is n; hbench's is 200,000. The graph is SplitMix64's. C, Rust, Go and Zig keep the edges and weights in flat arrays and reuse one distance array and one heap. Faun keeps the edges and weights as lists, and the heap as a list of records that grows by `append` and shrinks from its end, and builds a fresh distance list and heap for each source.
