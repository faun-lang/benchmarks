# Calculator

Works out a line such as `let x = 2; x * (3 + 4)`, with names for values and the usual order of operations. It is a whole parser in miniature: each rule of the arithmetic is a function that returns a value and the text after it.

The size is the number of lines. One in a hundred is malformed or uses a name that was never given, and prints `error`. C++ keeps each line's names in a `std::unordered_map` where C searches an array.
