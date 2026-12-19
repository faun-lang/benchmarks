# Access log

Reads a web server's log, and prints the pages that sent the most. It parses the format servers such as Apache and nginx write, where the request is in quotes and `-` means nothing was sent, and it counts the lines it can't read instead of stopping at them.

The size is the number of lines. One in a hundred is damaged, and a few pages get most of the requests. C, C++, Rust, Go and Zig take the log a line at a time. C++ reads it with `std::getline` from `std::cin`, which by default stays in step with C's `stdio` and so reads a character at a time, and keys its `std::unordered_map` by a copy of each path, where C keys klib's `khash.h` by a copy of each new one. Faun and Goose read all of it first, which shows in their memory, and Goose's map is keyed by parts of that text, so no path is copied.
