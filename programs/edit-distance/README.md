# Edit distance

Counts how many letters must be added, dropped or changed to turn one word into another, as a spelling checker does. `kitten` becomes `sitting` in three. The answer for two words is built from the answers for their beginnings, a row at a time, and only the last row is ever needed.

Standard input is lines of two words, the second the first misspelt, and the size is the number of lines. For each line the program prints the two words and their distance, as `kitten sitting 3`, or `not two words`.

C keeps the row in a variable-length array on the stack and splits each line with `strtok`. C++ keeps the row in a `std::vector` filled by `std::iota`, and splits each line as a `std::string_view`. Rust keeps the row in a `Vec` collected from a range, made for each pair, and splits each line with `split_once`. Go keeps the row in a slice made for each pair, and splits each line with `strings.Cut`. Zig allocates the row for each pair from the general-purpose allocator and frees it when the pair is done. Goose keeps the row in a growable array made for each pair, splits each line with `split_once`, and gathers its output in an array that it writes out in large pieces. Faun builds each row anew from the one before, by recursion over the row above and the second word, and matches each line's words against a list pattern.
