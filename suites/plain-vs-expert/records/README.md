# Records

Logs events of four kinds, which carry nothing, three numbers, a number and a word, or two numbers, and adds the log up four times. It measures a list of values of different sizes.

The size is how many events. `main.c` allocates each event on its own, adding it up through a table of functions as C++'s virtual methods do, and its word is a further allocation. Rust's list is of tagged unions, its word a `String`. `expert.c` is a list of tagged unions that keeps the word in fifteen bytes of the union. Zig's list is of tagged unions, its word an allocation of its own.
