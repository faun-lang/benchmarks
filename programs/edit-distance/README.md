# Edit distance

Counts how many letters must be added, dropped or changed to turn one word into another, as a spelling checker does. `kitten` becomes `sitting` in three. The answer for two words is built from the answers for their beginnings, a row at a time, and only the last row is ever needed.

Standard input is lines of two words, the second the first misspelt, and the size is the number of lines. For each line the program prints the two words and their distance, as `kitten sitting 3`, or `not two words`.

C keeps the row on the stack, C++ in a `std::vector`, and Rust, Go, Zig and Goose in an array of their own for each pair. Faun builds each row anew from the one before.
