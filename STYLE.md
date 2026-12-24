# Writing programs

How to write a program here, and when to change one. [README.md](README.md#adding-a-program) says which files a program has.

## Which programs

- **Ones people know.** Readers look for the classic problems, and want to see how each language does them.
- **Ones that work alike.** An optimisation that helps one program and not its like is too narrow, and only a suite that has both shows it.
- **Ones the languages tie on.** A tie is a result, and no reason to leave a program out.
- **Ones chosen before they are timed.** What a program does is the reason to add it, and how a language fares on it is no reason to add it or drop it.

## Who writes it

Picture someone who knows the language well and is given the program's README. They read the documentation of what they use, and heed the compiler's warnings and the usual linter. They write the program once, clearly, for a colleague to read. **They have no profiler:** they never time it, and never look at what it compiles to.

What that costs in each language is what we measure: how good its compiler is, how good its library is, and how fast the obvious way to write something turns out to be. So a slow program is not a fault to fix. Where the obvious way hides a trap, the trap is part of the result.

## The same task

Settle this first, since no spelling makes up for it. The README is the task, and it is the same for every language:

- **The same algorithm,** with the same steps in the same order where the README gives them.
- **The same information.** If one program is told a length, a capacity or that its input is sorted, all are.
- **The same data,** laid out as the README says where it says. Where it doesn't, the language's usual way.
- **The same work.** Leave a compiler no excuse to skip any or do it ahead of time: vary each round's input, and print something that depends on all of it. Where one still finds a way, as with a program whose rounds a suite fixes, the README says what it does.

Where a language cannot do what the README asks, it does the nearest thing its own people would, and the README says so. Goose, for one, has no general heap and no arrays of growing arrays, so its trees are kept in one growing array, and its lists of lists in another.

## The spelling

- **The standard library before a helper,** and nothing outside it. If the README names the steps of an algorithm, write those steps.
- **The usual name before the clever one.** Use what the documentation shows first, unless the documentation or a warning says that something else fits the case.
- **Formulas as the README has them.** Index a matrix as `a[i * n + k]` if that is how it is given, rather than working out how to help the compiler.
- **The unstable sort** wherever the library has one and the order of ties can't show in the output. Otherwise the sort it has.
- **Numbers read by a function that reports a bad one.** In C, that is `strtoull` and not `scanf` or `atoi`.
- **Each node allocated on its own** where a program is about allocation, the way the language does that.
- **No** intrinsics, `unsafe`, threads, arenas or pools, hints such as `inline` or `restrict`, or flags of a program's own.
- The size argument can be read however is simplest, `atoi` included. The harness always passes a good one.

## Changing a program

A change to how a program is written needs a reason its writer would have had without timing it:

1. The README asks for something else.
2. A compiler warning or a linter points at it, for more than looks.
3. The documentation of what it uses says to.
4. It isn't how people write the language now.

"It is faster" is not on the list, in either direction. A program tuned past what its writer would do goes back to the plain way, though it gets slower. If a benchmark is the only way to find out, leave the program alone, and say in its README what the language is doing.

Hold a change to every language: if the reason applies to another's program, that changes too. If you can't tell what the plain way is, have a few people, or a few AI agents, write the program from its README without seeing the others or any figure, and take what most of them do.

Take most care with a language whose compiler you work on. You know what it likes, and its other users don't.

A program that is changed keeps its old figures, marked as such on the site, until it is measured again.

## The files

- A program is one file in each language, opening with a one-line comment. What several programs share is written out in each.
- A file stands on its own. Its comments say why, in its own language's terms, and never mention another language's program.
- The README's first paragraph says what the program does and what it measures. Next comes the task: what the argument means, what is read, each step, and what is printed.
- Its last paragraph gives each language a sentence, starting with the language's name, that says what its program does where they differ. It never says "the others" or "as Rust does".
- Neither a README nor a source quotes a time, a size or how one language compares with another. The results have those.
