# Library

Code that more than one program uses, each by a path from its own folder, as a Faun program does here:

```
package {uses: {rng: "../../../lib/rng/rng"}}

import rng {next, seeds}
```

- [`rng`](rng/rng.fn) is xorshift64, the generator Goose's benchmarks draw their input from, with the stream of states, the numbers below a bound and the letters they pick. It follows Goose's `rng.goose`, so it is under Goose's [Apache license](../suites/goose-bench/LICENSE). [`rng.zig`](rng/rng.zig) is the same in Zig, which imports only files inside a module's folder, so its programs are built with it as a module of its own, named `rng` in `languages.toml`.

A library published elsewhere is not used.

`bench.py` copies this folder beside each program it builds, in the repo's layout, so the path holds, and a program that names this folder is measured again when anything here changes. A program's size counts its own source and not what it uses from here, as C's counts no header it includes.
