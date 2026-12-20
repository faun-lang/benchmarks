# Spectral norm

Estimates the largest singular value of an infinite matrix by the power method, multiplying a vector by the matrix's corner and its transpose over and over. It measures floating-point arithmetic, division above all, over long arrays. After the benchmarks game's [spectral-norm](https://benchmarksgame-team.pages.debian.net/benchmarksgame/description/spectralnorm.html).

The argument is the length `n` of the vector. The matrix's entry in row `i` and column `j`, counting from zero, is `1 / ((i + j)(i + j + 1)/2 + i + 1)`, worked out each time it is needed rather than stored. Starting from `u` of `n` ones, ten rounds each set `v` to `u` times the `n` by `n` corner and then its transpose, and `u` to `v` times both in turn, each sum taken in order of the column. The program prints `sqrt(u·v / v·v)` to nine decimal places.

C, C++, Rust, Go, Zig and Goose fill arrays in place, computing an entry's denominator in integers; Go rounds each product with `float64(…)` so that it is not fused with a sum. Faun's lists never change, so each multiplication builds a new list, and it keeps the indices as floats, which are exact at these sizes.
