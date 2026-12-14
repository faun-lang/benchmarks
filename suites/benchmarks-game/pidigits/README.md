# Pidigits

Prints the first digits of pi, ten to a line, by the unbounded spigot algorithm. It measures arithmetic on integers thousands of digits long: multiplying by small numbers, adding and comparing.

The size is the number of digits. Neither C nor Rust has big integers in its standard library, so each writes a small signed one by hand. Go uses `math/big`, and Faun its own `Int`. The game's C uses GMP instead.
