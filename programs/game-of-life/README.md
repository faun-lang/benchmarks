# Game of Life

Runs Conway's Game of Life: a live cell with two or three live neighbours stays alive, and an empty one with exactly three comes to life. It starts from a glider gun, on a grid whose edges meet, and visits every cell and its eight neighbours in each generation, so it measures looking things up in a grid.

The argument is the number of generations, and standard input is the pattern, `pattern.txt`: a line for each row of the grid, `#` for a live cell and `.` for an empty one. The program prints the grid after the last generation in the same way.

C, C++, Rust, Go, Zig and Goose keep the cells a row after another and write each generation into a second grid, then swap the two. C++ keeps its cells in a `std::vector<bool>`, which packs eight to a byte where the others take a byte for each. In Faun a grid is a list of rows, and each generation is a new grid made from the last.
