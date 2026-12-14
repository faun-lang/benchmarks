# Formats

Work nearly every program does on bytes and text: two digests and a JSON parser. Where a language's standard library has the job, its program uses it, as [METHODOLOGY.md](../../METHODOLOGY.md#rules-for-programs) says; where it has not, the program writes it plainly by hand.

| Program          | C       | Rust    | Go              | Faun         |
| ---------------- | ------- | ------- | --------------- | ------------ |
| [md5](md5)       | by hand | by hand | `crypto/md5`    | `lib/md5`    |
| [sha256](sha256) | by hand | by hand | `crypto/sha256` | `lib/sha256` |
| [json](json)     | by hand | by hand | `encoding/json` | `lib/json`   |

Faun's are the libraries in Faun's own repo, `crates/frontend/examples/libraries`, copied into [`lib`](../../lib) at the revision `flake.lock` pins, since the compiler the flake builds does not carry them. The digests read their input as Faun's ratchet feeds its own md5 and sha256: random bytes on standard input, the digest printed as lowercase hex. The C md5 and sha256 are the C twins the ratchet measures Faun against.

The JSON document is the one Faun's json library is benchmarked with: an array of user records with integers, floats, escaped and non-ASCII strings, booleans, null, and objects and arrays inside them. Each program parses it into a tree and walks the tree, so the document is read in full; none writes it back, since Go's `encoding/json` keeps an object's members in a map and would write them in another order.

## License

The programs, and Faun's libraries they use, are under [Faun's license](../../lib/LICENSE-faun).
