# plb2

[plb2](https://github.com/attractivechaos/plb2) is Attractive Chaos's programming language benchmark v2: small programs written as uniformly as possible across many languages, to measure the language itself rather than its libraries. Two of its four are here.

| Benchmark | What it stresses                             |
| --------- | -------------------------------------------- |
| [bedcov]  | an array of records read as an interval tree |
| [matmul]  | a tight floating-point loop over arrays      |

C, Rust and Go are plb2's own programs, as rustfmt and gofmt lay them out, and so is Zig's matmul, plb2's only Zig program of these two. Zig's bedcov is this repo's, after plb2's C. Goose's are the ports in Goose's own repository, `bench/plb2/goose`, as their author wrote them; they read their size from their argument already. What differs from plb2's own suite:

- Zig's matmul is ported to Zig 0.16, which changed how `main` gets its arguments and refuses a variable that never changes, and laid out by zig fmt. It prints to standard output with six decimals, where plb2's prints to standard error.
- A program takes its size as an argument: how many intervals, and n. plb2's Rust and Go have theirs compiled in.
- matmul's full size is 2000, not 1500, and every language prints six decimals, as plb2's C does.
- Two bugs are fixed: plb2's Rust bedcov made one interval fewer than asked, and its Go found a node's parent wrongly in the tree's index.
- plb2's sudoku is left out, since the everyday programs' own [solver](../../programs/sudoku) does the same work on puzzles it reads.
- nqueen is left out, for Koka's [nqueens](../../programs/nqueens).
- Faun searches and walks the tree by recursion where the others keep a stack of their own. Zig's bedcov sorts with Zig's standard sort, where plb2's C sorts by radix.
- C keeps plb2's `static inline` and Goose's matmul its `simd fn`, though the [rules](../../METHODOLOGY.md#rules-for-programs) here give no hints to the compiler.

## License

plb2's programs, and those that follow them, are under [CC0](LICENSE). Goose's ports are under Goose's [Apache license](../goose-bench/LICENSE).

[bedcov]: ../../programs/bedcov
[matmul]: ../../programs/matmul
