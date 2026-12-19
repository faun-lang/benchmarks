// Game of Life: run a pattern for some generations, and print the last.
#include <cstddef>
#include <iostream>
#include <print>
#include <string>
#include <utility>
#include <vector>

class Grid {
public:
    static Grid read(std::istream& in) {
        Grid grid;
        for (std::string line; std::getline(in, line); grid.height++) {
            grid.width = line.size();
            for (char cell : line) grid.cells.push_back(cell == '#');
        }
        return grid;
    }

    // Whether there is life at a place, which may be past an edge.
    bool is_alive(std::size_t x, std::size_t y) const {
        return cells[y % height * width + x % width];
    }

    int neighbours(std::size_t x, std::size_t y) const {
        std::size_t left = x + width - 1, above = y + height - 1;
        int count = 0;
        for (std::size_t dy = 0; dy < 3; dy++)
            for (std::size_t dx = 0; dx < 3; dx++)
                if (dx != 1 || dy != 1) count += is_alive(left + dx, above + dy);
        return count;
    }

    // The next generation, written into `next`, a grid of the same size.
    void step(Grid& next) const {
        for (std::size_t y = 0; y < height; y++) {
            for (std::size_t x = 0; x < width; x++) {
                int count = neighbours(x, y);
                next.cells[y * width + x] = count == 3 || (count == 2 && is_alive(x, y));
            }
        }
    }

    void print() const {
        for (std::size_t y = 0; y < height; y++) {
            std::string row;
            for (std::size_t x = 0; x < width; x++) row += is_alive(x, y) ? '#' : '.';
            std::println("{}", row);
        }
    }

private:
    std::size_t width = 0, height = 0;
    std::vector<bool> cells; // a row after another
};

int main(int argc, char** argv) {
    std::ios::sync_with_stdio(false);
    if (argc < 2) {
        std::println(stderr, "usage: game-of-life GENERATIONS < PATTERN");
        return 2;
    }
    Grid grid = Grid::read(std::cin), next = grid;
    for (unsigned long left = std::stoul(argv[1]); left > 0; left--) {
        grid.step(next);
        std::swap(grid, next);
    }
    grid.print();
}
