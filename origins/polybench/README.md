# PolyBench

[PolyBench/C](https://sourceforge.net/projects/polybench/) is a suite of loop nests over arrays, from linear algebra, data mining and stencil codes, that compiler researchers use to test loop optimisation: each is a kernel of a few lines in a `kernel_` function, its input made by a formula in `init_array`. Its programs are in C alone, so these are this repo's own: four of version 4.2.1's kernels, written in every language with PolyBench's loops as they are, in 64-bit floats.

| Kernel        | What it stresses                       |
| ------------- | -------------------------------------- |
| [jacobi-2d]   | a stencil into a new grid, vectorized  |
| [seidel-2d]   | a stencil in place, each point waiting |
| [lu]          | triangular loops, a column at a time   |
| [correlation] | square roots, division, column sums    |

PolyBench's `gemm` and its other matrix products are left out, as [matmul](../../programs/matmul) is one already, and so are the image kernels of [Kernels](../kernels).

What differs from PolyBench:

- Each program does its kernel a few times over, and each round's input is PolyBench's formula with the round's number added, so no round repeats another's work. A program's size is the arrays' side, and its time steps and rounds are fixed in it.
- A program prints its size and a checksum: the sum of its output, each value in millionths and cut to a whole number, where PolyBench prints every value.
- Every language does each sum in PolyBench's order and fuses no multiply with an add, so all print the same. Go rounds each product added to or taken from another value with `float64(…)`, which keeps it from fusing the two.
- Where a kernel's input is changed beyond the round's number, its README says why.

C, Rust, Go, Zig and Goose keep each matrix in one array, row after row, and index it as PolyBench does. Goose's, Rust's and Go's indexing checks its bounds; C's and Zig's ReleaseFast build does not. Faun has no loops: a stencil from one grid into another maps the grid to a new one, and work in place folds over the indices, `put`ting each value, which writes over the list where nothing else holds it.

## License

PolyBench/C is under Ohio State University's [license](LICENSE), and so are these programs, which follow it.

[jacobi-2d]: ../../programs/jacobi-2d
[seidel-2d]: ../../programs/seidel-2d
[lu]: ../../programs/lu
[correlation]: ../../programs/correlation
