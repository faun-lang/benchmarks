# Formats

Work nearly every program does on bytes and text: two digests and a JSON parser. Where a language's standard library has the job, its program uses it, as [METHODOLOGY.md](../../METHODOLOGY.md#rules-for-programs) says; where it has not, the program writes it plainly by hand.

| Program          | C, Rust | Go              | Zig        | Faun             |
| ---------------- | ------- | --------------- | ---------- | ---------------- |
| [md5](md5)       | by hand | `crypto/md5`    | std.crypto | [md5][md5]       |
| [sha256](sha256) | by hand | `crypto/sha256` | std.crypto | [sha256][sha256] |
| [json](json)     | by hand | `encoding/json` | std.json   | [json][json]     |

Goose writes the digests by hand, as C and Rust do, and parses JSON with its standard library's `json`. Faun's are libraries of its own project, each in a repository of its own, which a program depends on by the URL of a release's bundle, as [`lib`](../../lib/README.md) says. The digests read random bytes on standard input and print the digest as lowercase hex.

The JSON document is an array of user records with integers, floats, escaped and non-ASCII strings, booleans, null, and objects and arrays inside them. Each program parses it into a tree and walks the tree, so the document is read in full; none writes it back, since Go's `encoding/json` keeps an object's members in a map and would write them in another order.

## License

The programs are under [this repo's license](../../LICENSE).

[md5]: https://github.com/faun-lang/md5
[sha256]: https://github.com/faun-lang/sha256
[json]: https://github.com/faun-lang/json
