# Harris

Finds corners in a colour image by the Harris response: its gray's gradients across and down, by a Sobel stencil, their three products summed over each 3x3 square, and `det - 0.04 trace²` of the matrix they make. It measures stencils that feed stencils, over four planes of floats.

It is Halide's [apps/harris](https://github.com/halide/Halide/blob/main/apps/harris/harris_generator.cpp). As its `filter.cpp` does, it has no boundary condition and gives the response only at pixels three in from each edge. Sixteen rounds; the checksum is in millionths.

C, Rust, Go, Zig and Goose write the gray and the three products into arrays and the response into a fourth. Faun keeps the products as a list of records, maps every position to a response or to 0 outside the border, and sums them.
