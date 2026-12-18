# Errors that add up

Prices a file of orders such as `apple 3 250`, and says what is wrong with each one it can't. A file that isn't there is a different matter, and stops the program. Every step can fail in its own way: in Faun each names its own errors, and `?` gathers them into one set that the compiler checks is handled.

The size is the number of orders. One in twenty is wrong. Rust declares the set of errors by hand, Go tells errors apart when the program runs, and C returns a code and leaves the details in a struct. Zig's errors carry no values, so it returns one of a declared set, which the compiler checks is handled, and leaves the details in a struct as C does. Goose, like C, returns each error beside the price, pointing at the word at fault in the order. Faun and Goose read every order before pricing any, and the others take them a line at a time, which shows in the memory.

C++ came to this suite after this program, which has none yet.
