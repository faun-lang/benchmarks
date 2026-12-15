# Histogram

Equalizes the brightness of a colour image of bytes: it counts how many pixels have each brightness, adds the counts up, and moves each pixel's brightness to where it ranks, keeping its colour. It measures counting into 256 bins, a running sum, and converting between bytes and floats.

It is Halide's [apps/hist](https://github.com/halide/Halide/blob/main/apps/hist/hist_generator.cpp). The brightness is kept in an array of floats between the two passes, where Halide works it out again. Twelve rounds; the checksum is the sum of every byte.

C, Rust, Go, Zig and Goose count into a fixed array of 256 and write three planes of bytes. Faun counts by updating a list of 256 counts, which has one owner and so changes in place, adds them with `trail`, and maps the pixels to each plane.
