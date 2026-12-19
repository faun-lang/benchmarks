# LZ77

Compresses n mebibytes of generated log text by LZ77, finding matches through a hash table of the last position of each four bytes, decompresses it, checks the round trip, and prints the compressed size and an FNV-1a hash of what came back. It measures comparing and copying bytes, and reads that jump around a table.

The size is mebibytes of text; hbench's is 16. C, Rust, Go and Zig write into buffers allocated at their largest size. Faun grows the compressed and decompressed bytes as lists by appending, keeps the table as a list of `U32`, appends a run of literals as a slice of the source, and copies a match a byte at a time from what it has already decompressed. A failed round trip exits with status 1, where C aborts.
