# Csv

Compares Faun's [csv](https://github.com/faun-lang/csv) with the [csv](https://docs.rs/csv) crate.

- **`parse-plain`, `parse-quoted`** parse trips into rows of fields, and total the rows and the bytes in the fields. The quoted trips have commas, quotes and line breaks in their fields.
- **`decode-trips`** reads the trips into records by the names of their columns, with an identifier, two texts, a float and a count that may be empty, and totals each.
- **`encode`** writes the rows of the quoted trips as CSV.
- **`stream`** adds up one column of a larger file, read from standard input a part at a time.

Round `r`, counting from zero, adds a row with `r` in front of the trips, so that each round has a value of its own. `stream` reads its input once, whatever the number of rounds. `inputs.py` prints the trips.

Rust's program derives the record's decoding with serde. For `stream` it finds the column once and reads every row into the same buffer. Faun's looks the column up by name in every row.
