# SHA-256

Hashes standard input with SHA-256 and prints the digest in hex, as `sha256sum` does. It measures arithmetic on 32-bit words in a tight loop.

The size is how many random bytes are read. Go uses `crypto/sha256`, which uses the processor's SHA instructions where it has them. Faun uses the sha256 library's one-shot digest, and reads its input whole first, as Faun's ratchet does, which shows in its memory. C and Rust write the hash by hand and read a piece at a time.
