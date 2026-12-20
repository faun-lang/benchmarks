# Binary search tree

Inserts numbers into a binary search tree, which keeps smaller ones to the left and larger ones to the right, and measures it. It measures many small nodes allocated one at a time and walks down a tree whose shape the input decides, with a tree type that takes any item that has an order.

The input is a whole number below a billion on each line, in no order, and the size is the number of lines. A number already in the tree is left out. The program prints `size` and the number of numbers in the tree, then `height` and the number of nodes on its longest path from the root, each on a line of its own.

C, C++, Rust, Go and Zig allocate each node on its own, with `malloc`, `std::make_unique`, `Box::new`, `&Tree{}` and Zig's general allocator, and set a child in place. Goose keeps the nodes in one growable array, each linked to its children by an offset, and walks down to an insert with a loop, as Goose's own guide does. In Faun the tree never changes: an insert builds again the path down to the new node and shares the rest.
