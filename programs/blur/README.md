# Blur

Softens a square image of bytes 64 times, each pixel with the eight around it, and prints the sum of the pixels. It measures indexing a flat array, where bounds are checked in some languages and not in others. After Goose's [blur](https://github.com/aardappel/goose/blob/master/bench/goose/blur.goose).

The argument is n, the image's width and height. The image's pixels, row after row, are the low bytes of the xorshift64 states (shifts 13, 7 and 17) that follow 12345, and a second image starts black. Each pass sets each pixel of one image inside its edge to the sum of the other image's pixel at the same place four times, those beside it twice and those at its corners once, divided by 16 and rounded down; the passes go from the first image to the second and back 32 times, and the edges never change. The program prints the sum of the first image's pixels.

Each language keeps each image in one array of bytes and works out each pixel's index from its row and column. Rust, Go and Goose check the bounds of each index unless the compiler proves them, and C and Zig's ReleaseFast build check none. `tuned.c` and `tuned.rs` take three rows at a time, C's through pointers marked `restrict` and Rust's by windows of three, which leaves the compiler no bounds to check. Faun maps over the image, building it anew on each pass.
