// Edit distance: how many letters to change to turn one word into another.
#include <algorithm>
#include <cstddef>
#include <iostream>
#include <numeric>
#include <print>
#include <string>
#include <string_view>
#include <vector>

std::size_t distance(std::string_view from, std::string_view to) {
    // How far the letters of `from` so far are from each beginning of `to`.
    std::vector<std::size_t> row(to.size() + 1);
    std::iota(row.begin(), row.end(), 0);
    for (char letter : from) {
        std::size_t corner = row[0]++;
        for (std::size_t i = 0; i < to.size(); i++) {
            std::size_t change = corner + (letter != to[i]);
            corner = row[i + 1];
            row[i + 1] = std::min({change, row[i] + 1, corner + 1});
        }
    }
    return row[to.size()];
}

int main() {
    std::ios::sync_with_stdio(false);
    for (std::string line; std::getline(std::cin, line);) {
        std::string_view words = line;
        auto space = words.find(' ');
        if (space == std::string_view::npos) {
            std::println("not two words");
            continue;
        }
        auto from = words.substr(0, space), to = words.substr(space + 1);
        std::println("{} {} {}", from, to, distance(from, to));
    }
}
