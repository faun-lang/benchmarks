# Flate

Compares Faun's [flate](https://github.com/faun-lang/flate) with [flate2](https://docs.rs/flate2), using its default backend, and [zip](https://docs.rs/zip).

- **`decompress-*`** decompress a zlib stream that Python's zlib made.
- **`fastest-*`, `default-*`, `smallest-*`** compress with zlib at each of the library's levels, and at levels 1, 6 and 9 of flate2.
- **`unzip`** opens an archive of files of 20,000 bytes each and reads all of them.
- **`zip`** makes one.

The inputs are a server's access log, random words, and noisy image rows as PNG filters them. `input.py` prints them. The archives hold the log.

The compressing cases print only whether the data shrank, since the two libraries make different choices. The [library's README](https://github.com/faun-lang/flate#beside-rusts-crates) compares the sizes.
