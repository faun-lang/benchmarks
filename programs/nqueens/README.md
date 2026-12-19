# Nqueens

Counts the ways to place n queens on an n by n board with none attacking another, by extending every partial placement by one row at a time. It measures many short lists that share their tails, and a long list of them.

The size is the board's size. `main.c` and `main.go` keep each placement as a linked list that shares its tail with the one it extends; C, as upstream's C++, frees nothing. `main.zig` shares tails too, its lists from an arena freed only when the program ends. `main.rs` shares the tails through `Rc`. Faun's placements are lists, each copied when it is extended. Goose keeps each placement as a cell in one array, linked to the placement it extends by an offset, and every row's placements in one array of references after the last row's; it frees nothing until the end.
