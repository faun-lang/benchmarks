# Everyday programs

This repo's own programs of everyday kinds, each in every language of its [`suite.toml`](suite.toml), grouped by topic: parsing input, handling errors, grouping records, searching, and the like.

Each is something people write themselves. Where a library is what anyone would use, as for JSON, there is no program of writing it by hand. Quicksort and the binary search tree are the exceptions: anyone would use a library's, but they show a language well in a few lines. The shorter the better, so that each can be read at a glance.

Each C++ program that reads its input from `std::cin` first calls `std::ios::sync_with_stdio(false)`, as C++ programmers do where there is much to read. By default `std::cin` stays in step with C's `stdio`, which takes its characters one call at a time, and that cost several of the programs more than half their time. Their output goes through `std::println` to C's `stdout`, not `std::cout`, so there is no tie between the two to undo.

## License

These programs are under [this repo's license](../../LICENSE). `khash.h` is under the MIT license it carries.
