# Jacobi-2d

Averages each point of a grid with its four neighbours into a second grid, then back, for a hundred time steps, and prints the mean of the grid. It measures a stencil whose every point can be computed at once, which a compiler can vectorize. After PolyBench's [stencils/jacobi-2d](https://sourceforge.net/projects/polybench/).

The argument is n, the grids' width and height. The first grid has `(i * (j + 2) + 2) / n` at row `i` and column `j`, and the second `(i * (j + 3) + 3) / n`. Each time step sets each point of the second grid inside its edge to a fifth of the sum of the point at the same place in the first grid and its four neighbours, in the order centre, left, right, below, above, and then the first grid from the second the same way; the edges never change. The program prints the mean of the first grid's points, summed row by row, to six decimals.

C, C++, Rust, Go, Zig and Goose keep each grid in one array and write each into the other in place. Faun maps each grid to a new list, keeping the edge of the one it replaces.
