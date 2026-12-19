# Sudoku

Solves Sudoku puzzles by trying each digit in the first empty cell, going on from there, and coming back to try the next digit when that leads nowhere. Coming back means undoing what was tried. In Faun there is nothing to undo, since the board from before is still there. It measures deep recursion and small loops over an array.

The input, on stdin, is the size's number of puzzles, each a line of 81 digits, row by row, with 0 for an empty cell. They are one puzzle with its digits renamed and its rows and columns moved within their bands, so each takes as long. A digit fits a cell where no other cell of its row, its column or its box of nine has it. The program prints each solved board as a line of 81 digits, or `no solution`.

C, C++, Go, Rust, Zig and Goose write each digit into the board where it lies, and write the 0 back when none fits. Faun's board is a list it never changes: a digit tried makes a new board, and coming back is going on with the old one.
