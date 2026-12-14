# Library

Faun code that more than one program uses, each by a path from its own folder:

```
package {uses: {rng: "../../../lib/rng/rng"}}

import rng {next, seeds}
```

- [`rng`](rng/rng.fn) is xorshift64, the generator Goose's benchmarks draw their input from, with the stream of states and the letters they pick. It follows Goose's `rng.goose`, so it is under Goose's [Apache license](../suites/goose/LICENSE).

- [`md5`](md5/md5.fn), [`sha256`](sha256/sha256.fn) and [`json`](json/json.fn) are Faun's own libraries, copied from `crates/frontend/examples/libraries` in Faun's repo at the revision `flake.lock` pins, since the compiler the flake builds does not carry them. The [formats](../suites/formats) suite uses them. They are under [Faun's license](LICENSE-faun); bring them up to date by hand.

`bench.py` copies this folder beside each program it builds, in the repo's layout, so the path holds. A program's size counts its own `main.fn` and not what it uses from here, as C's counts no header it includes.
