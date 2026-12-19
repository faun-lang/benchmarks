# Koka's benchmarks

[Koka](https://github.com/koka-lang/koka) is a functional language that counts references and reuses a value's memory in place where its count is one. Its [benchmarks](https://github.com/koka-lang/koka/tree/master/test/bench) set this against C++, Haskell, OCaml, Java and Swift: they measure allocating, sharing and freeing many small values.

| Benchmark   | What it stresses                                |
| ----------- | ----------------------------------------------- |
| [rbtree]    | inserting into a red-black tree                 |
| [rbtree-ck] | a persistent red-black tree, old versions kept  |
| [deriv]     | symbolic derivatives, trees sharing their parts |
| [cfold]     | rebuilding an expression tree to fold constants |
| [nqueens]   | many short lists that share their tails         |

What differs from Koka's own suite:

- Koka's benchmarks are in none of the languages here, so these are this repo's own, each following the program its header names, but for `rbtree`'s C, below. Zig follows this repo's C in each, `rbtree` and `rbtree-ck` included. C stands in for C++: `deriv`'s, `cfold`'s and `nqueens`' C is upstream's C++, each class a struct that starts with its base and each `new` a function that allocates one.
- A program takes its size as an argument, where Koka's have their sizes compiled in.
- `rbtree`'s C is Koka's `test/fip/src/rbtree/rbtree-clrs.c`, which changes one tree in place, as _Introduction to Algorithms_ does. It builds the tree once and prints the count alone, as `rbtree.kk` does, where upstream builds it 10,000,000/n times and prints the total. Go, Zig and Goose follow that C; Rust and Faun follow Koka's functional tree. Upstream's C++, a `std::map`, is left out.
- `rbtree-ck` follows the Koka in every language, since upstream's C++ is marked as not working. C and Zig count references by hand and Rust uses `Rc`.
- `deriv`'s size is the number of derivatives, which Koka fixes at 10.
- `cfold` does the work of Koka's `test`, an expression 16 deep worked n times, not its `main`, which works one 20 deep and needs a stack deeper than the usual 8 MB. Round i starts its numbers from i, so no round can be worked out before the program runs, and the two values are summed over the rounds. Constants are folded all the way down, as the Koka does, where the C++ folds only at the root: C's `const_folding` folds its operands first.
- `deriv`'s and `nqueens`' C frees nothing, as upstream's C++ does not, and their Zig takes its nodes from an arena freed only at the end; `cfold`'s C and Zig count references, since it works n trees where upstream works one.
- Goose has no heap: its trees and lists live in growing arrays, linked by offsets or named by their places, each freed whole when the scope that owns it ends, so nothing is freed a node at a time.
- In `nqueens`, Faun's placements are lists, each copied when it is extended, where the others share tails.
- Koka's `deriv`, `cfold` and `rbtree-ck` are adapted from Lean's `deriv`, `const_fold` and `rbmap_checkpoint`. Koka's `nqueens` stands for plb2's `nqueen`, and the binary trees are left out, as [bintrees](../../programs/bintrees) and the benchmarks game's [binary-trees](../../programs/binary-trees) have them.

## In-place benchmarks

[FP²: Fully in-Place Functional Programming](https://github.com/koka-lang/koka/tree/master/test/fip) (ICFP 2023) measures Koka programs that reuse each cell they give up for the one they build next. Each comes in a plain and a fully in-place version.

| Benchmark | What it stresses                               |
| --------- | ---------------------------------------------- |
| [msort]   | merge sort of a list: runs built and merged    |
| [qsort]   | quicksort of a list: parts built and joined    |
| [tmap]    | a shared tree copied with every number changed |

What differs from Koka's suite:

- The plain `-std` program is followed, not the fully in-place one, so each language reuses what its compiler or its program does on its own. Faun's lists are buffers, built by appending.
- The size is how many numbers, and the work is repeated a fixed number of times: a hundred sorts, a thousand copies of the tree. Koka repeats it 10,000,000/n times (100,000,000/n for tmap), which keeps the work nearly constant whatever the size. At the full size, 100,000, the two are the same.
- Each round differs by its number, as `cfold`'s do, so no round can be worked out once and its answer reused: round i of `msort` and `qsort` sorts a list made from seed i, where Koka sorts one list every time, and round i of `tmap` adds i to each number, where Koka adds 1.
- The numbers are unsigned 32-bit words, where Koka's are signed, so that every language here has the same type. The lists hold n numbers, not n+1.
- Koka's fip suite has C only for tmap and the in-place rbtree, so msort's and qsort's C, and every Rust, Go, Zig and Goose, are this repo's own. C, Rust, Go, Zig and Goose sort by relinking nodes: `qsort` the list's own, `msort` a copy's.
- tmap's `main.c` is Koka's `tmap-std.c`, changed to copy the tree a thousand times, adding the round's number, to sum in a word that wraps where its `int` overflowed, and to exit 2 without a size. Its pointer-reversing `tmap-fip.c` was slower, so there is no `tuned.c`.
- `qsort` is kept over Lean's array quicksort, `tests/bench/qsort`, which prints only the array's size. `rbtree`, the same as above, and `ftree` are left out.

## License

Koka's programs, and those that follow them, are under its [Apache license](LICENSE).

[rbtree]: ../../programs/rbtree
[rbtree-ck]: ../../programs/rbtree-ck
[deriv]: ../../programs/deriv
[cfold]: ../../programs/cfold
[nqueens]: ../../programs/nqueens
[msort]: ../../programs/msort
[qsort]: ../../programs/qsort
[tmap]: ../../programs/tmap
