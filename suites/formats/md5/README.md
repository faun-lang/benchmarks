# MD5

Hashes standard input with MD5, a piece at a time, and prints the digest in hex, as `md5sum` does. It measures arithmetic on 32-bit words in a tight loop, and reading input in pieces.

The size is how many random bytes are read. Go uses `crypto/md5`, Zig `std.crypto.hash.Md5`, Faun the md5 library, and C, Rust and Goose write the hash by hand.
