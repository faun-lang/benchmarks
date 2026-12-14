# Library

Faun code that more than one program uses, each by a path from its own folder:

```
package {uses: {rng: "../../../lib/rng/rng"}}

import rng {next, seeds}
```

- [`rng`](rng/rng.fn) is xorshift64, the generator Goose's benchmarks draw their input from, with the stream of states and the letters they pick. It follows Goose's `rng.goose`, so it is under Goose's [Apache license](../suites/goose/LICENSE).

`bench.py` copies this folder beside each program it builds, in the repo's layout, so the path holds. A program's size counts its own `main.fn` and not what it uses from here, as C's counts no header it includes.
