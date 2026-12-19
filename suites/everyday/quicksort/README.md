# Quicksort

Sorts numbers by splitting them around the first and sorting each side the same way. In Faun, matching on a list takes the first number and the rest in one step.

The size is how many numbers there are. C, C++, Rust, Go, Zig and Goose sort in place, as is usual in them, while Faun builds new lists. C++ reads the numbers with `std::cin`, which by default stays in step with C's `stdio`, so it reads more slowly than C's `scanf`.
