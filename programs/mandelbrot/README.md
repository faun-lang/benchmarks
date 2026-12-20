# Mandelbrot

Draws the Mandelbrot set on a square grid as a PBM bitmap, eight pixels to a byte. It measures floating-point arithmetic in a tight loop that can stop early. After the benchmarks game's [mandelbrot](https://benchmarksgame-team.pages.debian.net/benchmarksgame/description/mandelbrot.html).

The argument is the width and height `n` of the grid. The pixel in column `x` and row `y` stands for the point `c = 2x/n - 1.5 + (2y/n - 1)i`, and is set where `z`, from zero, stays within two of zero, `|z|² <= 4`, after each of fifty steps of `z = z² + c`. The program prints `P4`, a newline, `n n` and a newline, then each row from the top as bytes, the leftmost pixel in a byte's highest bit, the last byte of a row padded with zeros.

Every language computes each pixel by itself in double precision, in the same order of operations so that every pixel comes out the same. C, C++, Rust, Go and Zig write a byte at a time through a buffered writer, Goose into a buffer of its own written out every 64 KiB, and Faun a row at a time. Faun has no loops: a point's steps are a recursive function.
