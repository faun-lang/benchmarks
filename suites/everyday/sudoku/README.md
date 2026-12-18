# Sudoku

Solves Sudoku puzzles by trying each digit in the first empty cell, going on from there, and coming back to try the next digit when that leads nowhere. Coming back means undoing what was tried. In Faun there is nothing to undo, since the board from before is still there.

The size is the number of puzzles, each a line of 81 digits with 0 for an empty cell.

C++ came to this suite after this program, which has none yet.
