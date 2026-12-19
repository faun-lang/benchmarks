# Shapes

Reads a shape from each line, such as `rectangle 2 5`, and adds up their areas. A shape is one of three kinds, each with its own area, and a line that isn't one is counted, not a crash. It measures reading lines, splitting them into words, and choosing what to do by the kind of a value.

The input, on stdin, has a line for each of the size's shapes: `square SIDE`, `rectangle WIDTH HEIGHT` or `triangle BASE HEIGHT`, each number from 1 to 1000. One line in a hundred is malformed: a number missing or extra, a word where a number should be, or a circle. A triangle's area is rounded down. The program prints `total area A` and `bad lines B`.

C reads each line with `sscanf` and switches on a tag, C++ visits a `std::variant`, Go calls an `Area` method through an interface, Rust and Zig match on an enum, and Goose overloads `area` for each case of an enum. Faun matches a line's words against a list pattern for each shape, and folds the lines into the two counts. Faun reads every line before measuring any, and the others take them a line at a time.
