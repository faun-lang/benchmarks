# Bedcov

Makes two sets of random intervals, sorts the first and reads it as an implicit interval tree, each node holding the furthest end below it, and sums how much of each interval of the second the first covers. It measures reading an array of records in the jumps of a binary search.

The size is how many intervals each set has; upstream's is 1,000,000. C sorts by radix, Go by a radix of one bit, Rust, Zig and Faun by their standard sorts. C, Rust, Go and Zig walk the tree with a stack of their own, and Faun by recursion.
