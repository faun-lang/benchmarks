# Koka's benchmarks

[Koka](https://github.com/koka-lang/koka) is a functional language that counts references and reuses a value's memory in place where its count is one. Its [benchmarks](https://github.com/koka-lang/koka/tree/master/test/bench) set this against C++, Haskell, OCaml, Java and Swift, which makes them a fair test of Faun's own counting.

| Benchmark              | What it stresses                                |
| ---------------------- | ----------------------------------------------- |
| [rbtree](rbtree)       | inserting into a red-black tree                 |
| [rbtree-ck](rbtree-ck) | a persistent red-black tree, old versions kept  |
| [deriv](deriv)         | symbolic derivatives, trees sharing their parts |
| [cfold](cfold)         | rebuilding an expression tree to fold constants |
| [nqueens](nqueens)     | many short lists that share their tails         |

What differs from Koka's own suite:

- Koka's benchmarks have no C, Rust or Go, so these are this repo's own, each following the program its header names, but for `rbtree`'s C, below. C stands in for C++: `deriv`'s, `cfold`'s and `nqueens`' C is upstream's C++, each class a struct that starts with its base and each `new` a function that allocates one.
- A program takes its size as an argument, and exits 2 when it is missing or malformed. Koka's programs have their sizes compiled in.
- `rbtree`'s C is Koka's `test/fip/src/rbtree/rbtree-clrs.c`, which changes one tree in place, as _Introduction to Algorithms_ does. It builds the tree once and prints the count alone, as `rbtree.kk` does, where upstream builds it 10,000,000/n times and prints the total. Go follows that C; Rust and Faun follow Koka's functional tree. Upstream's C++, a `std::map`, is left out.
- `rbtree-ck` follows the Koka in every language, since upstream's C++ is marked as not working. C counts references by hand and Rust uses `Rc`.
- `deriv`'s size is the number of derivatives, which Koka fixes at 10.
- `cfold` does the work of Koka's `test`, an expression 16 deep worked n times, not its `main`, which works one 20 deep and needs a stack deeper than the usual 8 MB. Round i starts its numbers from i, so no round can be worked out before the program runs, and the two values are summed over the rounds. Constants are folded all the way down, as the Koka does, where the C++ folds only at the root: C's `const_folding` folds its operands first.
- `deriv`'s and `nqueens`' C frees nothing, as upstream's C++ does not; `cfold`'s counts references, since it works n trees where upstream works one.
- In `nqueens`, Faun's placements are lists, each copied when it is extended, where the others share tails.
- Koka's `deriv`, `cfold` and `rbtree-ck` are adapted from Lean's `deriv`, `const_fold` and `rbmap_checkpoint`, so they stand for those too. Koka's `nqueens` stands for plb2's `nqueen`, and the binary trees are left out, as [bintrees](../goose/bintrees) and the benchmarks game's [binary-trees](../benchmarks-game/binary-trees) have them.

## In-place benchmarks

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
- Koka's fip suite has C only for tmap and the in-place rbtree, so msort's and qsort's C, and every Rust and Go, are this repo's own. C, Rust and Go sort a copy of the list by relinking its nodes.
- tmap's `main.c` is Koka's `tmap-std.c`, changed to copy the tree a thousand times, to sum in a word that wraps where its `int` overflowed, and to exit 2 without a size. Its pointer-reversing `tmap-fip.c` was slower, so there is no `expert.c`.
- `qsort` is kept over Lean's array quicksort, `tests/bench/qsort`, which prints only the array's size. `rbtree`, the same as above, and `ftree` are left out.

## License

Koka's programs, and those that follow them, are under its [Apache license](LICENSE).
