# Sudoku

Solves plb2's 20 hard sudokus as exact cover, Attractive Chaos's kudoku: 729 choices of a digit for a cell against 324 constraints, filling first the constraint with fewest choices left and going back where one has none. It prints every solution. It measures small fixed arrays of counters changed and changed back in a deep search. [sudoku](../../everyday/sudoku) is this repo's own solver, among the everyday programs.

The size is how many times the 20 puzzles are solved; upstream's is 200. C, Rust, Go and Zig keep the steps of the search in arrays and backtrack in a loop. Faun searches by recursion, and keeps the counters in lists that each choice updates in place and puts back.
