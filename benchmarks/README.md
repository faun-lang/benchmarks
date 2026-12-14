# Benchmarks

Programs measured as the [examples](../examples) are, which the site does not show: a collection to test Faun against. [RESULTS.md](RESULTS.md) has the numbers as tables, and [`results`](results) every published run's samples. [METHODOLOGY.md](../METHODOLOGY.md) says what each number counts.

## Goose's benchmarks

[Goose](https://github.com/aardappel/goose) is a language with no heap, in which every value is built where it will stay. Its [benchmarks](https://github.com/aardappel/goose/blob/master/bench/results.md) show what that is worth against C++ and Rust, so they are what to hold Faun's own building of values in place to.

| Benchmark              | What it builds                           |
| ---------------------- | ---------------------------------------- |
| [sum](sum)             | a list of numbers: the control           |
| [push](push)           | a list of records, one at a time         |
| [strlist](strlist)     | a list of strings                        |
| [records](records)     | a list of values of different sizes      |
| [tree](tree)           | a binary tree                            |
| [interp](interp)       | a tree whose nodes are of four kinds     |
| [graph](graph)         | many small lists growing at once         |
| [words](words)         | a hash map with strings for keys         |
| [particles](particles) | records of floats, changed 200 times     |
| [sexp](sexp)           | trees parsed from text                   |
| [scene](scene)         | a tree changed in place                  |
| [calc](calc)           | many short-lived trees, a quarter failed |
| [bintrees](bintrees)   | the benchmarks game's binary trees       |
| [respond](respond)     | a record of strings and lists, as JSON   |
| [blur](blur)           | an image, sixteen times                  |

Each is in up to six rows:

- `main.goose` is Goose's own program, with the `rng.goose` it imports.
- `main.c` and `main.rs` are written as one first would: an allocation for each node and each string. They stand for Goose's idiomatic C++ and Rust.
- `expert.c` and `expert.rs` are written by someone who knows how the machine will run them: an arena of nodes naming each other by index, strings that are parts of the input, storage reserved at its final size. They stand for Goose's expert C++ and its Rust arenas. The tables call them `C+` and `Rust+`.
- `main.fn` is Faun written plainly.

What differs from Goose's own suite:

- A program takes its size as an argument. Goose's has it compiled in, so `main.goose` is built again for each size.
- C stands in for C++, and there is no Go.
- The sizes are Goose's small and medium ones.
- `calc` leaves out the count of nodes built, which a parser that returns early does not keep, and `sexp` the length of an error that never happens.
- `words` is measured against Goose's program that uses its standard dictionary, not the one with a table written by hand.
- `lru` is left out. It is a cache whose entries are unlinked and linked again where they lie, and a cache in Faun, which has no links to change, would be another program.

## Koka's benchmarks

[Koka](https://github.com/koka-lang/koka) is a functional language that counts references and reuses a value's memory in place where its count is one. Its [benchmarks](https://github.com/koka-lang/koka/tree/master/test/bench) set this against C++, Haskell, OCaml, Java and Swift, which makes them a fair test of Faun's own counting.

| Benchmark              | What it stresses                                |
| ---------------------- | ----------------------------------------------- |
| [rbtree](rbtree)       | inserting into a red-black tree                 |
| [rbtree-ck](rbtree-ck) | a persistent red-black tree, old versions kept  |
| [deriv](deriv)         | symbolic derivatives, trees sharing their parts |
| [cfold](cfold)         | rebuilding an expression tree to fold constants |
| [nqueens](nqueens)     | many short lists that share their tails         |

What differs from Koka's own suite:

- A program takes its size as an argument, and C stands in for C++. Koka's programs have their sizes compiled in.
- `rbtree`'s C and Go change one tree in place, as _Introduction to Algorithms_ does, following Koka's `test/fip/src/rbtree/rbtree-clrs.c`; its Rust and Faun follow Koka's functional tree. Upstream's C++, a `std::map`, is left out.
- `rbtree-ck` follows the Koka in every language, since upstream's C++ is marked as not working. C counts references by hand and Rust uses `Rc`.
- `deriv`'s size is the number of derivatives, which Koka fixes at 10.
- `cfold` does the work of Koka's `test`, an expression 16 deep worked n times, not its `main`, which works one 20 deep and needs a stack deeper than the usual 8 MB. Round i starts its numbers from i, so no round can be worked out before the program runs. Constants are folded all the way down, as the Koka does, where the C++ folds only at the root.
- `deriv`'s and `nqueens`' C frees nothing, as upstream's C++ does not; `cfold`'s counts references.
- In `nqueens`, Faun's placements are lists, each copied when it is extended, where the others share tails.
- Koka's `deriv`, `cfold` and `rbtree-ck` are adapted from Lean's `deriv`, `const_fold` and `rbmap_checkpoint`, so they stand for those too. Koka's `nqueens` stands for plb2's `nqueen`, and the binary trees are left out, as [bintrees](bintrees) and the examples' [binary-trees](../examples/binary-trees) have them.

## Koka's in-place benchmarks

[FP²: Fully in-Place Functional Programming](https://github.com/koka-lang/koka/tree/master/test/fip) (ICFP 2023) measures Koka programs that reuse each cell they give up for the one they build next. Each comes in a plain and a fully in-place version. Faun counts references too, so these show how much of that reuse it finds by itself.

| Benchmark      | What it stresses                               |
| -------------- | ---------------------------------------------- |
| [msort](msort) | merge sort of a list: runs built and merged    |
| [qsort](qsort) | quicksort of a list: parts built and joined    |
| [tmap](tmap)   | a shared tree copied with every number changed |

What differs from Koka's suite:

- The plain `-std` program is followed, not the fully in-place one. Faun's lists are buffers, built by appending.
- The size is how many numbers, and the work is repeated a fixed number of times: a hundred sorts, a thousand copies of the tree. Koka repeats it 10,000,000/n times (100,000,000/n for tmap), which keeps the work nearly constant whatever the size. At the full size, 100,000, the two are the same.
- The numbers are unsigned 32-bit words, where Koka's are signed, since Faun has no signed word. The lists hold n numbers, not n+1.
- C, Rust and Go sort a copy of the list by relinking its nodes.
- tmap's `main.c` is Koka's `tmap-std.c`, summing in a word that wraps where its `int` overflowed. Its pointer-reversing `tmap-fip.c` was slower, so there is no `expert.c`.
- `qsort` is kept over Lean's array quicksort, `tests/bench/qsort`, which prints only the array's size. `rbtree`, the same as above, and `ftree` are left out.

## Are We Fast Yet's benchmarks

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
- Mandelbrot, NBody, Queens, Bounce, List and Storage are left out: the first two are the examples' [n-body](../examples/n-body) and the benchmarks game's mandelbrot, and Koka's `nqueens` stands for Queens.

## plb2

[plb2](https://github.com/attractivechaos/plb2) is Attractive Chaos's programming language benchmark v2: small programs written as uniformly as possible across many languages, to measure the language itself rather than its libraries. Three of its four are here.

| Benchmark                  | What it stresses                             |
| -------------------------- | -------------------------------------------- |
| [plb2-sudoku](plb2-sudoku) | small arrays of counters in a deep search    |
| [bedcov](bedcov)           | an array of records read as an interval tree |
| [matmul](matmul)           | a tight floating-point loop over arrays      |

What differs from plb2's own suite:

- A program takes its size as an argument: the times the puzzles are solved, how many intervals, and n. plb2's Rust and Go have theirs compiled in.
- matmul's full size is 2000, not 1500, and every language prints six decimals, as plb2's C does.
- Two bugs are fixed: plb2's Rust bedcov made one interval fewer than asked, and its Go found a node's parent wrongly in the tree's index.
- sudoku is `plb2-sudoku`, beside the examples' own [solver](../examples/sudoku).
- nqueen is left out, for Koka's [nqueens](nqueens).
- Faun searches and walks the tree by recursion where the others keep a stack of their own.

## Lean's benchmarks

[Lean 4](https://github.com/leanprover/lean4/tree/master/tests/bench) counts references and writes in place as Koka does. Most of its benchmarks are here already, from Koka, which adapted them: `deriv` and `const_fold` are [deriv](deriv) and [cfold](cfold), and `rbmap_checkpoint` is [rbtree-ck](rbtree-ck). Its `qsort` sorts an array with the library's sort and prints only its size, so Koka's [qsort](qsort) stands for it.

| Benchmark              | What it stresses                        |
| ---------------------- | --------------------------------------- |
| [unionfind](unionfind) | scattered reads and writes in one array |

- `unionfind` drops the fuel Lean needs to see that a walk ends, and the errors for running out of fuel or a node out of range, which never happen.

## Adding a benchmark

1. Make a folder here with a `README.md` and a `main.fn`, and the program in whichever other rows of [`benchmarks.toml`](../benchmarks.toml) it has.
2. Add it to `benchmarks.toml` with its sizes.
3. Put what it should print at its `check` size in `expected.out`, and run `just test --only NAME`.
4. Run `just benchmarks`, which measures only what is new or changed.

A program the site should show goes in [`examples`](../examples) and `examples.toml` instead, in all four languages.

## Measuring a new compiler

`just update-faun`, then `nix develop -c just benchmarks`, which keeps the results before beside the new ones. `just compare` then shows what changed in Faun's instructions, time and memory. Instructions are the figure to follow: they hold still on a busy machine, where `just benchmarks --noisy` measures without waiting for quiet.

## License

Goose's programs, and the C and Rust that follow its C++ and Rust, are under its [Apache license](../LICENSE-goose). Each says in its first lines which of Goose's files it follows and how it was changed.

The programs that follow Koka's are under its [Apache license](../LICENSE-koka), and those that follow Lean's under [Lean's](../LICENSE-lean). plb2's are under [CC0](../LICENSE-plb2), except its sudoku, under the MIT license its C carries. Are We Fast Yet's programs are under the terms of the program each follows, which [LICENSE-are-we-fast-yet](../LICENSE-are-we-fast-yet) collects: Mario Wolczko's for Richards and DeltaBlue, the MIT license for Sieve, Towers, Permute and Json, the revised BSD license for CD, and the Apache license for Havlak. Each program says in its first lines which file it follows, under which license, and how it was changed.
