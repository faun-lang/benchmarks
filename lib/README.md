# Library

Code that more than one program uses, each by a path from its own folder, as a Faun program does here:

```
package {uses: {rng: "../../../lib/rng/rng"}}

import rng {next, seeds}
```

- [`rng`](rng/rng.fn) is xorshift64, the generator Goose's benchmarks draw their input from, with the stream of states, the numbers below a bound and the letters they pick. It follows Goose's `rng.goose`, so it is under Goose's [Apache license](../suites/plain-vs-expert/LICENSE). [`rng.zig`](rng/rng.zig) is the same in Zig, which imports only files inside a module's folder, so its programs are built with it as a module of its own, named `rng` in `languages.toml`.

A library published elsewhere is not copied here. A program depends on it as its language does, through the flake: a Cargo lockfile, a package from nixpkgs, or a URL that pins the library's exact bytes, as the [formats](../suites/formats) suite's Faun does with [md5](https://github.com/faun-lang/md5), [sha256](https://github.com/faun-lang/sha256) and [json](https://github.com/faun-lang/json), whose compiler downloads each once into its cache.

`bench.py` copies this folder beside each program it builds, in the repo's layout, so the path holds, and a program that names this folder is measured again when anything here changes. A program's size counts its own source and not what it uses from here, as C's counts no header it includes.
