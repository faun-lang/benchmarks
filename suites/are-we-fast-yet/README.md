# Are We Fast Yet's benchmarks

[Are We Fast Yet](https://github.com/smarr/are-we-fast-yet) compares compilers on the same programs in many languages, each written in a core language of objects, closures, arrays and strings, with its own small collections library rather than each language's own. Its larger programs are what to hold Faun's records, sums and lists to, where other languages have objects pointing at each other.

| Benchmark              | What it stresses                                  |
| ---------------------- | ------------------------------------------------- |
| [richards](richards)   | a scheduler: calls through a task's function      |
| [deltablue](deltablue) | a constraint solver: kinds of constraint, links   |
| [havlak](havlak)       | loop finding: graph walks, small sets, a map      |
| [json](json)           | a byte-at-a-time parser building a tree           |
| [cd](cd)               | balanced trees keyed by points, records of floats |
| [sieve](sieve)         | an array of flags, read and written               |
| [towers](towers)       | linked nodes, unlinked and relinked               |
| [permute](permute)     | recursion, and swaps in a small array             |

What differs from Are We Fast Yet's own suite:

- C, Rust and Go follow AWFY's C++, the nearest upstream, and write out the parts of its collections library each program uses. Rust keeps objects that point at each other in vectors that name them by index. Faun uses its own `List`, `Map`, `SortedMap` and `SortedSet`, and turns a class hierarchy into a sum.
- A program takes AWFY's inner iterations as its argument and prints whether it verified and counts that depend on the work, where AWFY's harness times the runs.
- `havlak`'s size is how many times the large graph's loops are found again, which AWFY fixes at 50; AWFY's own size, the small graph's 1500 runs, stays fixed. At larger values it would measure a linear-search set.
- `cd`'s size is the number of aircraft. Past about 667 the extra aircraft fly off the map, so the count of collisions stays at 14,484 and the larger sizes mostly measure the trees. Faun's `sin` and `cos` are fdlibm's, written out, since its standard library has none.
- DeltaBlue's strengths are numbers, not looked up by symbol in a dictionary.
- So that no run is an expression worked out once for all, each run's input differs: Json's document has the parse's number for its request counter, `towers` moves the tower between other piles in each run, Richards' counts and Havlak's loop counter carry on from the run before. Faun computed the constant runs when it compiled the program.
- Mandelbrot, NBody, Queens, Bounce, List and Storage are left out: the first two are the benchmarks game's [n-body](../benchmarks-game/n-body) and mandelbrot, and Koka's [`nqueens`](../koka/nqueens) stands for Queens.

## License

The programs that follow Are We Fast Yet's are under the terms [LICENSE](LICENSE) collects for each, as each program's first lines say.
