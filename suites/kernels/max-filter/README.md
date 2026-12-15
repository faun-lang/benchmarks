# Max filter

Replaces each pixel of a colour image with the brightest within a circle of radius 26 around it. Columns' maxima are kept for spans of 1, 2, 4, 8, 16 and 32 rows, each from the one before; a pixel's column across the circle is then two overlapping spans, and the filter is the brightest of 106 reads. It measures reads scattered over several planes, and comparisons rather than arithmetic.

It is Halide's [apps/max_filter](https://github.com/halide/Halide/blob/main/apps/max_filter/max_filter_generator.cpp). Its `log` and `floor` of a whole number are worked out as the number's highest bit. Its slices start 26 rows above the image, where a read can reach 27; Halide gives its pure definition there, the edge row, and this program the span's maximum, which the other read always includes, so the output is the same. Two rounds, so its size is smaller than the others'.

C keeps the six slices in one block, Goose in one array, and Rust, Go and Zig in an array each. Each works out once the rows and slice for each of the 53 columns across the circle. Faun keeps the slices as a list of lists and the columns as a list of records, and folds over them for each pixel.
