# Binary search tree

Inserts numbers into a tree that keeps smaller ones to the left and larger ones to the right. It shows a recursive type that works for any kind of item that has an order.

The size is how many numbers are inserted. The program prints the tree's size and height. In Faun the tree never changes: inserting gives a new one that shares what stayed the same. Goose keeps the nodes in one growing array, each linked to its children by an offset, and inserts with a loop down the tree rather than by recursion.

C++ came to this suite after this program, which has none yet.
