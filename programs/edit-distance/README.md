# Edit distance

Counts how many letters must be added, dropped or changed to turn one word into another, as a spelling checker does. `kitten` becomes `sitting` in three. The answer for two words is built from the answers for their beginnings, a row at a time, and only the last row is ever needed.

The size is the number of pairs of words. C keeps the row on the stack, and C++ in a `std::vector`, as the other languages keep it in a list of their own.
