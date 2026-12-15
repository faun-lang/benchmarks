# Matmul

Multiplies two n-by-n matrices of doubles by the plain triple loop, row by row, and prints the middle element of the product to six decimals. It measures a tight floating-point loop over arrays.

The size is n; upstream's is 1500. C keeps each matrix in one block with a pointer to each row, Rust as a vector of vectors, Go in one flat slice, and Zig in one block with a slice for each row, from the page allocator, never freed, as plb2's Zig has it. Faun keeps a list of rows and builds each row of the product anew for each element of `a`'s row.
