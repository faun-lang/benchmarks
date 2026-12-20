# Run-length encoding

Shortens each line by writing a run of one letter as the letter and how many there are, so `aaab` becomes `a3b1`. It shows walking through text a stretch at a time, and measures reading lines, comparing bytes and writing numbers as text.

Standard input is lines of runs of the letters `a` to `d`, most runs short, and the size is the number of lines. The program prints each line encoded, on a line of its own.

C and Zig write each run out as they find it, C with `printf` and Zig through a buffered writer. C++, Rust and Go build each line first: C++ with `std::format_to`, Rust with `write!` and Go by appending to a byte slice. Goose appends every line to one buffer, which it writes out whenever it passes 64 KB. Faun reads every line before it encodes any, and builds an encoded line from its first run and the rest encoded.
