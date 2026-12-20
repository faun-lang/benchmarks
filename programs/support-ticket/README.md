# Support tickets

Follows support tickets as they are assigned and closed, and turns down what should not happen to one, such as closing it twice. It measures a hash map keyed by text, and a small state machine whose states hold only what each needs, where the language can say so.

The input is an event on each line, `assign T12 ada` or `close T12`, and the size is the number of lines, with a ticket for every four. A ticket is open until something happens to it. Assigning it to someone makes it theirs, unless it is closed or theirs already, and closing it works only when it is assigned. The program prints how many tickets end assigned and how many closed, then how many events it turned down for each reason: `turned down: 84 already closed, 40 not assigned, 13 already assigned`.

In Faun, Rust, Zig and Goose a ticket is a tagged union, and in C++ a `std::variant`, so only an assigned ticket has an owner; C and Go keep a state beside a name that only that state uses. A step returns the next state or the reason it is turned down: a `Result`, a `std::expected`, an error union, an `error`, or a second value. C keeps the tickets in a hash table of its own, open addressing with linear probing. Zig and Goose read the whole input first and keep slices of it as ids and owners, where the others copy them; Faun's map never changes, and each step returns a new one.
