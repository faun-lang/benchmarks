# Blur

Softens a square image of bytes sixteen times, each pixel with the eight around it. It measures indexing a flat array, where bounds are checked in every language but C and Zig.

The size is the image's width. `main.c` and `main.rs` work out each pixel's index, and `expert.c` and `expert.rs` take a row at a time. Faun maps over the image, building it anew on each pass. Zig works out each pixel's index, and its ReleaseFast build checks no bounds, as C does not.
