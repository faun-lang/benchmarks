# Library

Faun code that more than one program uses, each by a path from its own folder:

```
package {uses: {rng: "../../../lib/rng/rng"}}

import rng {next, seeds}
```

- [`rng`](rng/rng.fn) is xorshift64, the generator Goose's benchmarks draw their input from, with the stream of states and the letters they pick. It follows Goose's `rng.goose`, so it is under Goose's [Apache license](../suites/goose/LICENSE).

Faun's own libraries are not copied here: each lives in its own repository, and a program depends on one of its releases by the bundle's URL, as the [formats](../suites/formats) suite does with [md5](https://github.com/faun-lang/md5), [sha256](https://github.com/faun-lang/sha256) and [json](https://github.com/faun-lang/json). The URL names the bundle by its hash, so it pins the library's exact bytes, and the compiler downloads it once into its cache. Moving to a newer release is changing the URL to the one its release notes give.

`bench.py` copies this folder beside each program it builds, in the repo's layout, so the path holds. A program's size counts its own `main.fn` and not what it uses from here, as C's counts no header it includes.
