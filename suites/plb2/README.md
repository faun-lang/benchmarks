# plb2

[plb2](https://github.com/attractivechaos/plb2) is Attractive Chaos's programming language benchmark v2: small programs written as uniformly as possible across many languages, to measure the language itself rather than its libraries. Three of its four are here.

| Benchmark        | What it stresses                             |
| ---------------- | -------------------------------------------- |
| [sudoku](sudoku) | small arrays of counters in a deep search    |
| [bedcov](bedcov) | an array of records read as an interval tree |
| [matmul](matmul) | a tight floating-point loop over arrays      |

C, Rust and Go are plb2's own programs, as rustfmt and gofmt lay them out, and so is Zig's matmul, plb2's only Zig program of these three. Zig's sudoku and bedcov are this repo's, after plb2's C. Goose's are the ports in Goose's own repository, `bench/plb2/goose`, as their author wrote them; they read their size from their argument already. What differs from plb2's own suite:

- Zig's matmul is ported to Zig 0.16, which changed how `main` gets its arguments and refuses a variable that never changes, and laid out by zig fmt. It prints to standard output with six decimals, where plb2's prints to standard error.
- A program takes its size as an argument: the times the puzzles are solved, how many intervals, and n. plb2's Rust and Go have theirs compiled in.
- matmul's full size is 2000, not 1500, and every language prints six decimals, as plb2's C does.
- Two bugs are fixed: plb2's Rust bedcov made one interval fewer than asked, and its Go found a node's parent wrongly in the tree's index.
- sudoku is beside the everyday programs' own [solver](../everyday/sudoku), which reads its puzzles.
- nqueen is left out, for Koka's [nqueens](../koka/nqueens).
- Faun searches and walks the tree by recursion where the others keep a stack of their own. Zig's bedcov sorts with Zig's standard sort, where plb2's C sorts by radix.
- C keeps plb2's `static inline`, Rust's sudoku its `#[inline(always)]` and Goose's matmul its `simd fn`, though the [rules](../../METHODOLOGY.md#rules-for-programs) here give no hints to the compiler.

## License

plb2's programs, and those that follow them, are under [CC0](LICENSE), but for its sudoku's MIT license, which the program carries. Goose's ports are under Goose's [Apache license](../plain-vs-expert/LICENSE).
