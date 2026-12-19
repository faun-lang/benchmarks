# Mandelbrot

Tests each point of an n-by-n grid for up to 256 steps of the Mandelbrot iteration, packs the points inside eight to a byte, and prints how many are inside and an FNV-1a hash of the bitmap. It measures branchy floating-point loops. The benchmarks game's [mandelbrot](../../benchmarks-game/mandelbrot) takes 50 steps and writes the bitmap out.

The size is n, a multiple of eight; hbench's is 2048. C, Rust, Go and Zig write each byte into one bitmap and count the points as they go. Faun builds each row as a list of bytes, folding the bits into each, and counts the points inside as the bitmap's set bits.
