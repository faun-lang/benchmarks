# Jacobi-2d

Averages each point of a grid with its four neighbours into a second grid, then back, for a hundred time steps. It measures a stencil whose every point can be worked out at once, which a compiler can vectorize.

It is PolyBench's [stencils/jacobi-2d](https://sourceforge.net/projects/polybench/), its two grids made each round by PolyBench's formulas with the round's number added. Four rounds of a hundred steps; the checksum is of the first grid, in millionths.

C, Rust, Go, Zig and Goose write each grid into the other in place. Faun maps each grid to a new list, keeping the edge of the one it replaces.
