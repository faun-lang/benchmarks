# Lean's benchmarks

[Lean 4](https://github.com/leanprover/lean4/tree/master/tests/bench) counts references and writes in place as Koka does. Most of its benchmarks are here already, from Koka, which adapted them: `deriv` and `const_fold` are [deriv](../koka/deriv) and [cfold](../koka/cfold), and `rbmap_checkpoint` is [rbtree-ck](../koka/rbtree-ck). Its `qsort` sorts an array with the library's sort and prints only its size, so Koka's [qsort](../koka/qsort) stands for it.

| Benchmark              | What it stresses                        |
| ---------------------- | --------------------------------------- |
| [unionfind](unionfind) | scattered reads and writes in one array |

- Lean's suite has `unionfind` only in Lean, so its C, Rust and Go are this repo's own, following `unionfind_clean.lean` function for function. C calls `union` `merge`, since `union` is a C keyword.
- `unionfind` drops the fuel Lean needs to see that a walk ends, and the errors for running out of fuel or a node out of range, which never happen.

## License

The programs that follow Lean's are under its [Apache license](LICENSE).
