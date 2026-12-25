# Regex

Compares Faun's [regex](https://github.com/faun-lang/faun/tree/main/examples/libraries/regex) with the [regex](https://docs.rs/regex) crate.

The first cases total the number and length of a pattern's matches in a text:

- **`literal`, `rare-literal`** search for a plain text, which is common in a log or rare in prose.
- **`alternation`** searches for five rare words at once.
- **`words`, `sized-words`** match nearly every word, or those of 8 to 11 letters.
- **`suffix`** searches for words by how they end, so most places tried fail late.
- **`capitals`** searches for a capitalized word and the word after it, if a comma follows.
- **`address`, `request`** find the addresses in a log, and the requests that failed.

The others use the rest of the library:

- **`lines`** counts the lines of a log that a pattern matches, a call for each line.
- **`replace`** replaces every number in a log.
- **`captures`** totals the length of what three groups capture in every request.
- **`compile`** compiles a pattern and matches one short text.

Round `r`, counting from zero, leaves out the first `r` bytes of the text, or puts `r` in the pattern where it is compiled, so that each round has a value of its own. The inputs are those of the programs here, printed by `input.py`.

Faun's matches are leftmost-longest and Rust's are leftmost-first. The patterns are ones where the two agree.
