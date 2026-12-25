# Json

Compares Faun's [json](https://github.com/faun-lang/json) with [serde_json](https://docs.rs/serde_json).

- **`parse-message`, `parse-numbers`, `parse-text`** parse a document into a tree of values and walk the tree to total what it holds: the number of values, the bytes in strings and names, and the sum of the numbers. The documents are the message of [the Json program](../../programs/json), long lists of floats, and posts with escapes and letters beyond ASCII.
- **`borrow-message`, `borrow-numbers`, `borrow-text`** do the same, with Rust's tree as lean as Faun's: a string without escapes stays in the document, and an object is a list of its members. `serde_json::Value`, which most programs use, copies every string and hashes every name.
- **`decode-orders`** reads a list of a thousand orders into records, and rejects a member the records do not have.
- **`encode-orders`** writes those records as JSON.
- **`encode-numbers`, `encode-text`, `pretty-message`** write a tree back as text, the last one indented.

Round `r`, counting from zero, puts `r` in front of the document, as `[r,` and `]` around it, so that each round has a value of its own. `inputs.py` prints the documents.

Rust's program derives the records' codecs with serde, which reads the text straight into a record, and turns on the features of serde_json that keep an object's members in order and read a float exactly. Faun's program writes the codecs out, and its library reads the text into a tree and the tree into a record.
