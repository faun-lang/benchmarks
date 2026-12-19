# Are We Fast Yet's benchmarks

[Are We Fast Yet](https://github.com/smarr/are-we-fast-yet) compares compilers on the same programs in many languages, each written in a core language of objects, closures, arrays and strings, with its own small collections library rather than each language's own. Its larger programs are of objects that point at each other, which each language here writes in its own way.

| Benchmark   | What it stresses                                  |
| ----------- | ------------------------------------------------- |
| [richards]  | a scheduler: calls through a task's function      |
| [deltablue] | a constraint solver: kinds of constraint, links   |
| [havlak]    | loop finding: graph walks, small sets, a map      |
| [json]      | a byte-at-a-time parser building a tree           |
| [cd]        | balanced trees keyed by points, records of floats |
| [towers]    | linked nodes, unlinked and relinked               |
| [permute]   | recursion, and swaps in a small array             |

What differs from Are We Fast Yet's own suite:

- AWFY has none of the languages here. Its ports are C++, C#, Crystal, Java, JavaScript, Lua, Python, Ruby, Smalltalk, SOM and SOMns; Go is an open request ([#7](https://github.com/smarr/are-we-fast-yet/issues/7)), and a Rust port ([#66](https://github.com/smarr/are-we-fast-yet/pull/66)) is a draft from 2022 that stopped part way. So every program here is this repo's translation of AWFY's C++, which AWFY names as the guide for a Rust port.
- C follows the C++ class by class, with its names in snake case: a struct for each class, a function for each method, and the parts of AWFY's `som` collections each program uses written out (`Vector`, `Set`, `IdentityDictionary`, and cd's `RedBlackTree`). What C cannot keep: a virtual method is a switch on a kind, or a function pointer and the task's record where Richards has a closure; json reads a byte where the C++ holds a one-character string; an exception is reported and ends the program; and `ObjectTracker` is the program freeing what it made.
- Rust keeps objects that point at each other in vectors that name them by index, since safe Rust has no shared pointers that can be written through, and matches on an enum where the C++ has subclasses. Go has an interface or a closure there. Zig follows the C with pointers, allocating from its general allocator, and switches on a tagged union where C switches on a kind. Faun uses its own `List`, `Map`, `SortedMap` and `SortedSet`, and turns a class hierarchy into a sum. Goose has no heap: it keeps a program's objects in grow-only arrays, linked by reference where nothing recurses and by index where something does, and turns a class hierarchy into an enum.
- A program takes AWFY's inner iterations as its argument, where AWFY's harness takes them with the outer iterations and times each, and prints whether it verified and counts that depend on the work.
- `havlak`'s size is how many times the large graph's loops are found again, which AWFY fixes at 50; AWFY's own size, the small graph's 1500 runs, stays fixed. At larger values it would measure a linear-search set.
- `cd`'s size is the number of aircraft. Past about 667 the extra aircraft fly off the map, so the count of collisions stays at 14,484 and the larger sizes mostly measure the trees.
- DeltaBlue's strengths are numbers, not looked up by symbol in a dictionary.
- So that no run is an expression worked out once for all, each run's input differs, in every language: Json's document has the parse's number for its request counter, `towers` adds the run number to each disk's size, a Richards scheduler starts its counts from where the last run's ended, and Havlak numbers each search's loops from where the last search's ended. A compiler could otherwise work out a constant run when it compiles the program.
- Mandelbrot, NBody, Queens, Bounce, List and Storage are left out: the first two are the benchmarks game's [n-body](../../programs/n-body) and mandelbrot, and Koka's [`nqueens`](../../programs/nqueens) stands for Queens.

## License

The programs that follow Are We Fast Yet's are under the terms [LICENSE](LICENSE) collects for each, as each program's first lines say.

[richards]: ../../programs/richards
[deltablue]: ../../programs/deltablue
[havlak]: ../../programs/havlak
[json]: ../../programs/json
[cd]: ../../programs/cd
[towers]: ../../programs/towers
[permute]: ../../programs/permute
