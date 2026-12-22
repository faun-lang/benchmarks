# Run-length encoding

Shortens each line by writing a run of one letter as the letter and how many there are, so `aaab` becomes `a3b1`. It shows walking through text a stretch at a time, and measures reading lines, comparing bytes and writing numbers as text.

Standard input is lines of runs of the letters `a` to `d`, most runs short, and the size is the number of lines. The program prints each line encoded, on a line of its own.

C reads a line at a time with `getline` and writes each run out with `printf` as it finds it. C++ reads a line at a time with `std::getline`, finds where each run ends with `find_first_not_of`, and builds each line with `std::format_to` before printing it. Rust reads a line at a time, splits it into runs with `chunk_by`, and builds each line with `write!` into a `String` before writing it through a `BufWriter`. Go reads a line at a time with a `bufio.Scanner`, builds each line by appending to a byte slice with `strconv.AppendInt`, and writes it through a `bufio.Writer`. Zig reads a line at a time and writes each run out through a buffered writer as it finds it. Goose reads a line at a time and appends every line to one buffer, which it writes out whenever it passes 64 KB. Faun reads a line at a time through `map_lines!`, which writes the encoded lines together, and builds an encoded line from its first run and the rest encoded.
