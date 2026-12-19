# Kernels

[Halide](https://halide-lang.org) is a language for image pipelines that keeps what a pipeline computes apart from how: each stage is a pure function of pixels, and a separate schedule says how to tile, fuse, vectorize and parallelize them. Its [apps](https://github.com/halide/Halide/tree/main/apps) are real pipelines from photography and vision, each a `*_generator.cpp` whose algorithm is a few lines. Halide's programs are in Halide alone, so these are this repo's own: six of them written as plain loops over arrays, a stage at a time, so they measure what each compiler makes of dense numeric loops: arithmetic on floats, stencils, layout in memory and the bounds it checks.

| Kernel           | What it stresses                         |
| ---------------- | ---------------------------------------- |
| [unsharp]        | a separable blur with clamped edges      |
| [harris]         | stencils feeding stencils                |
| [max-filter]     | maxima over a circle, from column maxima |
| [histogram]      | counting into bins, bytes and floats     |
| [iir-blur]       | a recurrence down columns, transposes    |
| [bilateral-grid] | scattering into a grid, reading it back  |

Halide's own [blur](https://github.com/halide/Halide/tree/main/apps/blur), a 3x3 box blur of 16-bit pixels, is left out, as [blur](../../programs/blur) is one already. That is a single integer stencil on bytes; these are pipelines of several stages on floats.

Each program follows its generator's algorithm, stage by stage, and leaves out its schedule. What differs from Halide's apps:

- A stage is computed whole into an array before the next reads it, as plainly written code does, where Halide's schedules fuse and tile stages. Nothing is vectorized or parallelized by hand.
- Pixels are 32-bit floats, as Halide's are, and each image is its colour planes one after another, as Halide's buffers are. Every language does each sum in the generator's order and fuses no multiply with an add, so all print the same.
- The image is not a photograph but values from xorshift64, the generator Goose's benchmarks use, which each program writes out. Each program has a number of rounds, and each round works on a window of an image as many rows taller, one row further down, so no round repeats another's work. The size is the window's width and height. A program prints the width and a checksum: the sum of its output, each value scaled and cut to a whole number.
- Parameters are those Halide's `filter.cpp` runs each app with, or the generator's defaults.

How each program's languages differ is in its README. Goose's, Rust's and Go's indexing checks its bounds; C's and Zig's ReleaseFast build does not. Go rounds each product added to another value with `float32(…)`, which keeps it from fusing the two. Faun has no loops and no arrays that change: each stage is a new list mapped from the last, read by position, and a scan is a `trail` or `fold`.

## License

Halide is under the [MIT license](LICENSE), and so are these programs, which follow it.

[unsharp]: ../../programs/unsharp
[harris]: ../../programs/harris
[max-filter]: ../../programs/max-filter
[histogram]: ../../programs/histogram
[iir-blur]: ../../programs/iir-blur
[bilateral-grid]: ../../programs/bilateral-grid
