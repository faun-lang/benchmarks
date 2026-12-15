# SHA-256

Hashes standard input with SHA-256 and prints the digest in hex, as `sha256sum` does. It measures arithmetic on 32-bit words in a tight loop.

The size is how many random bytes are read. Go uses `crypto/sha256`, which uses the processor's SHA instructions where it has them. Zig uses `std.crypto.hash.sha2.Sha256`, which would use them only in a build for a processor that has them, so not in this baseline build, and reads a piece at a time. Faun uses the sha256 library's one-shot digest, and reads its input whole first, which shows in its memory. C, Rust and Goose write the hash by hand and read a piece at a time.
