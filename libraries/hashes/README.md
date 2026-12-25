# Hashes

Compares Faun's [hashes](https://github.com/faun-lang/hashes) with [sha2](https://docs.rs/sha2), [blake3](https://docs.rs/blake3), [crc32fast](https://docs.rs/crc32fast) and [adler2](https://docs.rs/adler2).

- **`sha256-file`, `sha512-file`, `blake3-file`** hash the last round's digest and then the input, a mebibyte of random bytes, as one message.
- **`crc32-file`, `adler32-file`** continue the last round's checksum with the input.
- **`sha256-records`, `blake3-records`** hash each record of 64 bytes on its own, and then the last round's digest and all of theirs as one message.

`inputs.py` prints the input. Each program reads it before the first round.

The crates choose vector instructions, and sha2 the SHA instructions, by what the processor has. Faun's library is written without either, and has only what the compiler finds.
