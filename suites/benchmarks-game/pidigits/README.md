# Pidigits

Prints the first digits of pi, ten to a line, by the unbounded spigot algorithm. It measures arithmetic on integers thousands of digits long: multiplying by small numbers, adding and comparing.

The size is the number of digits. C uses GMP, Rust GMP through the `rug` crate, Go `math/big`, Zig its standard library's `std.math.big.int`, and Faun its own `Int`. C's and Rust's are the game's own, so these measure GMP more than the language. Goose's standard library has no big integers, so its program is the one in Goose's own repository, as its author wrote it, with integers of 64-bit limbs and the shortcuts of GMP's functions written out.
