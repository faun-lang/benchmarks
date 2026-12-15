# JSON

Parses a JSON document from standard input into a tree, and walks it to print how many values it holds, the sum of its integers, and how many bytes its strings and member names take. It measures a byte-at-a-time parser that builds many small values, and strings with escapes and text beyond ASCII.

The size is how many user records the document holds. Go uses `encoding/json`, keeping numbers as written so an integer is told from a float, Zig `std.json`, parsing into its `std.json.Value` tree, Faun the json library, and Goose its standard library's `json`, which keeps the tree's nodes in one array, so Goose walks the tree by going through the array. C and Rust write the parser by hand. Every program reads the whole document before parsing it.
