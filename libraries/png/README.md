# PNG

Compares Faun's [png](https://github.com/faun-lang/png) with Rust's [png](https://docs.rs/png).

- **`decode-*`** decode a file that Python made.
- **`fastest-*`, `default-*`** encode at the library's `Fastest` and `Default` levels, and at `Fast` and `Balanced` of the crate.

The images are 640 by 480, and `input.py` prints them: a photo in red, green and blue, with noise; a screenshot of text on panels, with alpha; and a chart of 12 colors with a palette, which is only decoded.

The encoding cases print only whether the file is smaller than the samples, since the two libraries make different choices. The [library's README](https://github.com/faun-lang/png#beside-rusts-crate) compares the sizes.
