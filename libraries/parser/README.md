# Parser

Compares Faun's [parser](https://github.com/faun-lang/parser) with [winnow](https://docs.rs/winnow), a library of parser combinators.

- **`calculator`** evaluates lines of arithmetic, each of which gives two names a value first. One line in a hundred is wrong, and its error message is written.
- **`json`** parses a document into a tree and walks it to count its values, the bytes in strings and names, and the sum of the numbers.

Round `r`, counting from zero, adds `r` to the end of each line, and puts `[r,` and `]` around the document. `inputs.py` prints the inputs.

Faun's program runs the library's own examples, `calculator.fn` and `json.fn`. Rust's has the same two grammars. Both name what each parser expects, build the same values, copy names and strings out of the input, and commit to an alternative once it has read a bracket, a keyword or an operator. Rust's numbers in the calculator are 64-bit integers, where Faun's are of any size.

Rust is built with link-time optimization, as winnow gains much from it and a program that parses a lot would set it.
