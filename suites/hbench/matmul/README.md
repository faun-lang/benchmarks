# Matmul

Multiplies two n-by-n matrices of doubles in i-k-j order, and prints the trace and the sum of every seventh element of the product, in millionths. It measures a floating-point loop over arrays that outgrow the caches. Every element is a multiple of 1/512, so every sum is exact and the answer does not depend on the order of the additions.

The size is n; hbench's is 512. C, Rust, Go and Zig keep each matrix in one flat array. Faun keeps a list of rows, builds each row of the product as the rows of `b` added up, each scaled by the element of `a`'s row in its place, and flattens the product to read it. [plb2's matmul](../../plb2/matmul) multiplies by the plain i-j-k loop.
