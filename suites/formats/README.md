# Formats

Work nearly every program does on bytes and text: two digests and a JSON parser. Where a language's standard library has the job, its program uses it, as [METHODOLOGY.md](../../METHODOLOGY.md#rules-for-programs) says; where it has not, the program writes it plainly by hand.

| Program          | C       | Rust    | Go              | Faun             |
| ---------------- | ------- | ------- | --------------- | ---------------- |
| [md5](md5)       | by hand | by hand | `crypto/md5`    | [md5][md5]       |
| [sha256](sha256) | by hand | by hand | `crypto/sha256` | [sha256][sha256] |
| [json](json)     | by hand | by hand | `encoding/json` | [json][json]     |

Faun's are its own libraries, each in a repository of its own, which a program depends on by the URL of a release's bundle, as [`lib`](../../lib/README.md) says. The digests read their input as Faun's ratchet feeds its own md5 and sha256: random bytes on standard input, the digest printed as lowercase hex. The C md5 and sha256 are the C twins the ratchet measures Faun against.

The JSON document is the one Faun's json library is benchmarked with: an array of user records with integers, floats, escaped and non-ASCII strings, booleans, null, and objects and arrays inside them. Each program parses it into a tree and walks the tree, so the document is read in full; none writes it back, since Go's `encoding/json` keeps an object's members in a map and would write them in another order.

## License

The programs are under [this repo's license](../../LICENSE), the Zero-Clause BSD that Faun's libraries are under too.

[md5]: https://github.com/faun-lang/md5
[sha256]: https://github.com/faun-lang/sha256
[json]: https://github.com/faun-lang/json
