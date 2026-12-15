# Bilateral grid

Smooths a gray image without blurring across its edges. Each 8 by 8 block of pixels is gathered into a column of a coarse grid by brightness, each cell a sum and a count; the grid is blurred along each of its three axes, and each pixel reads its value back from the eight cells around it in place and brightness. It measures scattering into a 3D grid, stencils along each of its axes, and reading it back by trilinear interpolation.

It is Halide's [apps/bilateral_grid](https://github.com/halide/Halide/blob/main/apps/bilateral_grid/bilateral_grid_generator.cpp), with the generator's spatial sigma of 8 and the range sigma of 0.1 its usage suggests. The grid is laid out with x fastest, then y, then brightness, and has two cells past each edge for the blur. Twelve rounds; the checksum is in millionths.

C, Rust, Go and Zig keep each cell as two floats, Goose as an `f32[2]` whose arithmetic is memberwise, and each writes the blurs into three more grids. Faun's cell is a record with `add` and `scaled`, a grid's cells a list, and each blur a new grid mapped from the last; the gathering folds over the blocks, updating the grid's list in place.
