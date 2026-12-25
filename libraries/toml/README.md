# Toml

Compares Faun's [toml](https://github.com/faun-lang/toml) with [toml](https://docs.rs/toml), the crate Cargo's authors keep.

- **`parse-lock`, `parse-settings`** parse a document into a tree of values and walk the tree to total what it holds: the number of values, the bytes in strings and keys, and the sum of the numbers. The documents are a lock file, an array of a thousand tables, and the settings of a hundred services, with comments, headers inside headers, keys with dots, inline tables, dates and floats.
- **`decode-settings`** reads the settings into records, and rejects a key the records do not have.
- **`encode-settings`** writes the tree of the settings as TOML.

Round `r`, counting from zero, puts `round = r` in front of the document, so that each round has a value of its own. `inputs.py` prints the documents.

Rust's program derives the records' codecs with serde, and turns on the feature of the crate that keeps the order of keys. Faun's program writes the codecs out.
