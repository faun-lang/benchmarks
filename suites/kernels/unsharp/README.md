# Unsharp

Sharpens a colour image: its gray is blurred by a 7-tap Gaussian down and then across, and each pixel is scaled by how far its gray stands above the blur. It measures a separable filter over a float image, with its edges clamped.

It is Halide's [apps/unsharp](https://github.com/halide/Halide/blob/main/apps/unsharp/unsharp_generator.cpp), with its sigma of 1.5. Its four weights, `exp(-x²/2σ²) / (√(2π) σ)`, are written as the floats they come to, since Faun's library has no `exp`. Sixteen rounds.

C, Rust, Go, Zig and Goose write each stage into an array: the gray, the blur down, and the output, the blur across computed as each output pixel is. C and Rust take the seven rows a pixel's blur reads first, and the others work out each index. Faun maps each stage from a range of positions into a new list, and clamps a row at the top by subtracting naturals, which stop at zero.
