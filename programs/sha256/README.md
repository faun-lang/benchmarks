# SHA-256

Hashes 32 zero bytes by SHA-256, written in the program, then hashes the digest, and that digest, again and again, as key stretching does. Each hash pads its message to one 64-byte block and runs the compression function's 64 rounds, so it measures 32-bit rotations, additions and logic on a few words. After hbench's [SHA-256](https://github.com/hlangdev/hbench/tree/5dae7ac/benchmarks/06_sha256).

The argument is the number of hashes. The program prints the last digest in hexadecimal, 64 digits; at 1 it is the digest of 32 zero bytes, `66687aad…`.

C, C++, Rust, Go, Zig and Goose compress whole blocks of the message where it lies and pad its last bytes in a 128-byte array on the stack, keeping the eight words of the state and the 64 words of the schedule in arrays. Faun builds the padded message as a list, cuts it into blocks with `blocks`, builds each block's schedule by appending to a list, and runs the 64 rounds as a fold carrying the eight working words as a record.
