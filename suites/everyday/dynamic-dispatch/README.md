# Dynamic dispatch

Sends every number through a list of stages, such as `add 7` and `multiply 3`, that is only known once a file is read. Each stage has to find its own code while the program runs.

The size is how many numbers go through. Rust and Go call a method through an interface, and C and Zig through a pointer to a function. Faun and Goose have no such calls: a stage is one of a known set of kinds, and matching on it picks the code. That suits a set you control. It can't take a stage the program has never heard of, which the other four can.

C++ came to this suite after this program, which has none yet.
