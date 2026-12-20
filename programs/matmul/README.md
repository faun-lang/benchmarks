# Matmul

Multiplies two n-by-n matrices of doubles by the plain triple loop and prints the middle element of the product. It measures a tight floating-point loop over arrays. After plb2's [matmul](https://github.com/attractivechaos/plb2/blob/master/src/c/matmul.c).

The argument is n. Both matrices have `1 / n / n * (i - j) * (i + j)`, worked out from the left, at row `i` and column `j`. The product is formed row by row: for each `k`, row `k` of the second matrix, scaled by element `k` of the first matrix's row, is added to the product's row. The program prints the element of the product at row and column `n / 2`, to six decimals.

C, C++, Rust, Zig and Goose keep each matrix in one array, row after row, and index it; Go takes each row as a slice, and rounds each product with `float64(…)`, which keeps it from fusing the product with the addition, as no other language does. Faun keeps a list of rows, and builds each row of the product anew for each element of the first matrix's row.
