# Fibonacci

Finds a Fibonacci number by the recursive definition, working the same smaller ones out over and over. It does almost nothing but call a function, so it measures what a call costs, and how much of the repeated work the compiler sees and shares.

The argument is n. The nth Fibonacci number is n itself where n is less than 2, and otherwise the sum of the two before it, each found by calling the same function again. The numbers are 64-bit integers, and no result is kept to be used again. The program prints the nth number.

C and C++ write the definition as a function on `long`. Rust and Zig write it as a function on `u64`, whose overflow neither checks when built for release. Go writes it as a function on `int`. Goose writes it as a function on `i64`, marked `recursive`, as a function that calls itself must be; its compiler expands the function once inside itself, which lets the C compiler that follows share the calls that repeat. Faun writes it as two clauses on `U64`, the first for n less than 2. Blood uses a recursive function on `u64`. Roc uses a recursive function on `U64` with a single `if` for both base cases.
