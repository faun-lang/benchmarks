# Game of Life

Runs Conway's Game of Life: a live cell with two or three live neighbours stays alive, and an empty one with exactly three comes to life. It starts from a glider gun, on a grid whose edges meet, and prints where it ends up.

The size is the number of generations. Each one visits every cell and looks at its eight neighbours, so this measures looking things up in a grid. In Faun a generation is a new grid made from the last, and the others write into a second grid or make a new one. C++ keeps its cells in a `std::vector<bool>`, which packs eight to a byte where C's `bool` array takes a byte for each.
