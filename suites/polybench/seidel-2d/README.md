# Seidel-2d

Averages each point of a grid with its eight neighbours, in place, row by row, so that each point uses those above and to its left as they already are this step, for twenty time steps. It measures a loop that no compiler can vectorize, each point waiting on the last.

It is PolyBench's [stencils/seidel-2d](https://sourceforge.net/projects/polybench/), its grid made each round by PolyBench's formula with the round's number added. Four rounds of twenty steps; the checksum is in millionths.

C, Rust, Go, Zig and Goose write each point over the grid. Faun folds over the points, `put`ting each into the grid it is given.
