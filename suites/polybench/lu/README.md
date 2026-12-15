# LU

Factors a square matrix into a lower triangle with ones on its diagonal and an upper triangle, in place and without pivoting. It measures triangular loops, the innermost of which reads a column, against the grain of memory.

It is PolyBench's [linear-algebra/solvers/lu](https://sourceforge.net/projects/polybench/). PolyBench makes its matrix positive definite by multiplying a triangular one by its transpose, a matrix product as much work as the factorisation, so each round's matrix here is diagonally dominant instead, the size on its diagonal and elsewhere the row's and column's numbers and the round's added and taken modulo the size, over the size, which factors as safely. Two rounds; the checksum is of the factored matrix, in millionths.

C, Rust, Go, Zig and Goose factor the matrix where it lies. Faun folds over its rows and columns, `put`ting each value into the matrix it is given.
