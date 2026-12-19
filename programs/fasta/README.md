# Fasta

Writes three DNA records sixty bases to a line: the first repeats a fixed sequence, and the other two draw bases at given frequencies from a linear congruential generator. It measures writing output a byte at a time and a small table lookup per byte.

The size is a third of the bases in the second record. Its output is the input of [k-nucleotide](../k-nucleotide). C and Zig draw each number in single precision, and Go and Goose in double. Rust and Faun compare whole numbers instead, which picks the same bases.
