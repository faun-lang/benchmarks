// Nqueens: count the ways to place n queens on an n by n board, a row at a time.
#include <memory>
#include <print>
#include <string>
#include <vector>

// A placement: the column of the queen in each row so far, the latest first.
struct Queen;
using Placement = std::shared_ptr<const Queen>;

struct Queen {
    int column;
    Placement before;
};

bool safe(int column, const Queen* queen) {
    for (int rows = 1; queen; queen = queen->before.get(), rows++) {
        if (column == queen->column || column == queen->column + rows || column == queen->column - rows)
            return false;
    }
    return true;
}

std::vector<Placement> extend(int size, const std::vector<Placement>& placements) {
    std::vector<Placement> extended;
    for (const Placement& placement : placements) {
        for (int column = 0; column < size; column++) {
            if (safe(column, placement.get()))
                extended.push_back(std::make_shared<const Queen>(column, placement));
        }
    }
    return extended;
}

int main(int argc, char** argv) {
    int size = argc > 1 ? std::stoi(argv[1]) : 8;
    std::vector<Placement> placements{nullptr};
    for (int row = 0; row < size; row++) placements = extend(size, placements);
    std::println("{}", placements.size());
}
