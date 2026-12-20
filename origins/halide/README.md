# Halide

[Halide](https://halide-lang.org) is a language for image processing that keeps an algorithm apart from its schedule: how its loops are ordered, tiled, vectorised and run in parallel. Its [apps](https://github.com/halide/Halide/tree/11a22b4/apps) are real pipelines from photography and vision. These programs do the work of five of them, each written as the plain loops a programmer would write without Halide, one thread and no vector intrinsics, so they measure what each compiler makes of ordinary loop nests over images.

Each program's README says what it does and how it differs from the one it follows.

- [bilateral-grid](../../programs/bilateral-grid)
- [camera-pipe](../../programs/camera-pipe)
- [histogram](../../programs/histogram)
- [local-laplacian](../../programs/local-laplacian)
- [nl-means](../../programs/nl-means)

## License

Halide's apps, and the programs that follow them, are under its [MIT license](LICENSE).
