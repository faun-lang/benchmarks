# Push

Appends records of two numbers to a list one at a time, and keeps every 64th aside to add up afterwards. It measures a list growing while parts of it are still wanted.

The size is how many records. C and Rust keep the index of each record set aside, since a growing array moves, where Goose keeps a reference. `expert.c` and Rust reserve the list at its final size first, as Goose's expert C++ and its Rust do. Faun takes every 64th of the finished list. Zig lets its list grow and keeps indices, as `main.c` does.
