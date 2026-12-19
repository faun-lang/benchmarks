# Support tickets

Follows support tickets as they are assigned and closed, and turns down what shouldn't happen, such as closing one twice. A ticket is open, assigned to someone, or closed by someone. In Faun, Rust and Zig each state holds only what it needs, so an open ticket can't have an owner by mistake. C++ does too, with a `std::variant` of the three, and returns a `std::expected` of the next state or a refusal as Rust returns a `Result`. Go and C keep a state beside a name that is only sometimes meant. C keeps its tickets in a hash table of its own, open addressing by FNV-1a, and parses each line with `sscanf`; C++ keeps them in a `std::unordered_map` and reads the words with `>>`.

The size is the number of events. There is a ticket for every four of them. Goose's states hold only what they need, as Faun's and Rust's do. It reads every event first, so its map's keys and the names it holds are parts of the input, with nothing copied.
