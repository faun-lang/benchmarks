# Goose bench

Goose's benchmarks of building values in place, in plain C and Rust and in C and Rust tuned as Goose's expert tiers are. They come from Goose's [`bench`](https://github.com/aardappel/goose/tree/master/bench) and are under [Goose's license](LICENSE).

[Goose](https://github.com/aardappel/goose) is a language with no heap, in which every value is built where it will stay. Its [benchmarks](https://github.com/aardappel/goose/blob/master/bench/results.md) show what that is worth against C++ and Rust, so they measure how each language builds values in place.

| Benchmark   | What it builds                           |
| ----------- | ---------------------------------------- |
| [sum]       | a list of numbers: the control           |
| [push]      | a list of records, one at a time         |
| [strlist]   | a list of strings                        |
| [records]   | a list of values of different sizes      |
| [tree]      | a binary tree                            |
| [interp]    | a tree whose nodes are of four kinds     |
| [graph]     | many small lists growing at once         |
| [words]     | a hash map with strings for keys         |
| [particles] | records of floats, changed 200 times     |
| [sexp]      | trees parsed from text                   |
| [scene]     | a tree changed in place                  |
| [calc]      | many short-lived trees, a quarter failed |
| [bintrees]  | the benchmarks game's binary trees       |
| [respond]   | a record of strings and lists, as JSON   |
| [blur]      | an image, sixteen times                  |

Each has a plain version in each language, and some a tuned one in C and Rust:

- `main.goose` is Goose's own program, with the `rng.goose` it imports written into it, so that each program is one file.
- `main.c` and `main.rs`, the plain versions, are Goose's idiomatic C++, in C, and its first Rust: an allocation for each node and each string.
- `tuned.c` and `tuned.rs` are its expert C++, in C, and its Rust arenas: an arena of nodes naming each other by index, strings that are parts of the input, storage reserved at its final size. They are tuned versions, as [the methodology](../../METHODOLOGY.md) has them.
- `main.fn` is this repo's Faun, written plainly, since Goose's suite has none.
- `main.zig` is this repo's Zig, also written plainly: an allocation for each node and each string from its general allocator.

The C and Rust are Goose's programs, spelled as Goose's are. They are copies, so moving to a newer Goose with `nix flake update goose` means bringing them up to date by hand. What differs from Goose's own suite:

- A program takes its size as an argument. Goose's has it compiled in, so `main.goose` is built again for each size.
- Each C and Rust program is one file, so the few helpers of Goose's `bench.h` and `bench.rs` it uses are copied into it. Rust is laid out by rustfmt.
- There is no Go, and C stands in for C++, since this repo builds C. Each C program follows its C++ variant's structure, names and algorithm, written out by hand:
  - a `std::vector` is a pointer, a length and a room that doubles from one, or that is allocated at its final size where the C++ reserves;
  - a `std::string` is such a buffer of chars, and a `string_view` a pointer and a length. C allocates every string, where libstdc++ keeps one of up to 15 bytes inline, so the C of strlist, records, sexp and respond allocates where the C++ does not;
  - `unique_ptr` and `delete` are a function that frees each node, at the end or as the C++ would;
  - virtual methods, in interp and records, are a table of functions at the start of each node, and `std::variant` a tagged union;
  - calc's thrown errors are a code returned up through each level, which frees what it built as the C++ unwinding does;
  - graph's lambda over a vertex's edges is a loop where it is used, blur's width is passed to `blur` rather than a global, and C formats numbers with `snprintf`.
- Where Goose has two C++ variants of one tier, the C follows one. `main.c` follows the first idiomatic one, as records' virtual methods and words' map of owned strings. `tuned.c` follows strlist's flat offsets rather than `string_view`s, interp's tagged union rather than `std::variant`, and graph's two-pass layout rather than its arena.
- Where Goose has one Rust program, as for sum, push and records, it is `main.rs` and there is no `tuned.rs`.
- particles has only its elementwise C++ and Rust. Goose's per-component and split-array ones, and graph's arenas, are left out.
- words' `main.c` has a hash table of its own, since C has no hash map, where the C++ uses `std::unordered_map`.
- Rust spells sexp's and calc's `gen` as `r#gen`, since edition 2024 reserves the word.
- The sizes are Goose's small and medium ones, but for the full sizes of `interp`, `bintrees` and `blur`, which are raised to 24, 19 and 4096 so that their data outgrows the caches. At Goose's sizes it fit in them.
- `calc` leaves out the count of nodes built, which a parser that returns early does not keep, and `sexp` the length of an error that never happens.
- `words` is measured against Goose's program that uses its standard dictionary, not the one with a table written by hand.
- `lru` is left out. It is a cache whose entries are unlinked and linked again where they lie, which a language with no links to change, as Faun, would write as another program.

## License

Goose's programs, and the C and Rust that follow its C++ and Rust, are under its [Apache license](LICENSE), as is the xorshift64 generator every language's program writes out after its `rng.goose`. Each program says in its first lines which of Goose's files it follows and how it was changed.

[sum]: ../../programs/sum
[push]: ../../programs/push
[strlist]: ../../programs/strlist
[records]: ../../programs/records
[tree]: ../../programs/tree
[interp]: ../../programs/interp
[graph]: ../../programs/graph
[words]: ../../programs/words
[particles]: ../../programs/particles
[sexp]: ../../programs/sexp
[scene]: ../../programs/scene
[calc]: ../../programs/calc
[bintrees]: ../../programs/bintrees
[respond]: ../../programs/respond
[blur]: ../../programs/blur
