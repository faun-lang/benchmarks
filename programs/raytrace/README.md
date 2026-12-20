# Raytrace

Traces a ray through each pixel of a picture of six shiny spheres over a checkered floor, with a shadow, a highlight and up to four reflections, and prints the mean colour. It measures floating-point arithmetic on small records, square roots, and branches on what a ray hits. After hbench's [raytrace](https://github.com/hlangdev/hbench/tree/5dae7ac/benchmarks/12_raytrace).

The argument is n, the picture's width and height in pixels. The ray through each pixel starts at the camera and meets the nearest sphere or the floor, which is lit by one light unless a sphere stands between them, and is reflected from it, up to four times; a ray that meets nothing takes the sky's colour. The program prints the mean of the pixels' red, green and blue, each clamped to between 0 and 1, to six decimals.

Every language makes the same operations in the same order; Go rounds each product with `float64(…)`, which keeps it from fusing the product with an addition, as no other language does. C, C++, Go, Zig and Goose mark a ray that meets nothing with an infinite distance; Rust returns an `Option`, and Faun a `Result`. Rust and C++ give their vectors operators, and Goose's `+` and `-` work on any struct of floats. Faun has no loops: it folds over the spheres and the pixels and follows the reflections by recursion.
