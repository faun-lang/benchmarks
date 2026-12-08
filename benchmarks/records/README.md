# Records

Logs events of four kinds, which carry nothing, three numbers, a number and a word, or two numbers, and adds the log up four times. It measures a list of values of different sizes.

The size is how many events. `main.c` is a tagged union whose word is an allocation, as Rust's `String` is. `expert.c` keeps the word in fifteen bytes of the union.
