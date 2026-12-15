# IIR blur

Blurs a colour image by a first-order recursive filter: each row is mixed half and half with the blurred row above it, going down, then with the one below it, going back up, and the image is turned on its side; done twice, that blurs the columns and then the rows. It measures a loop whose every row depends on the last, and writing a plane transposed, against the grain of memory.

It is Halide's [apps/iir_blur](https://github.com/halide/Halide/blob/main/apps/iir_blur/iir_blur_generator.cpp), with the alpha of 0.5 its `filter.cpp` passes. Twelve rounds; the checksum is in millionths.

C, Rust, Go, Zig and Goose blur a plane into a scratch array a row at a time, then write it transposed into another. Faun keeps a plane as a list of rows: a `trail` down the rows makes each from the one before, another goes back up, and the transpose maps each column to a new row.
