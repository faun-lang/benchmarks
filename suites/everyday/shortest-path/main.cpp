// Shortest path: count the steps across a maze of `#` walls and `.` floor.
#include <cstddef>
#include <iostream>
#include <optional>
#include <print>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

// How many steps there are from `start` to `goal`. A place is its offset in
// the maze's text, and the one below it is `stride` further on.
std::optional<unsigned> walk(std::string& maze, std::size_t stride, std::size_t start,
                             std::size_t goal) {
    // Places are reached in order of how far they are, each of them once.
    std::vector<std::size_t> reached{start}, next;
    maze[start] = '#';
    for (unsigned steps = 0; !reached.empty(); steps++) {
        for (std::size_t at : reached) {
            if (at == goal) return steps;
            for (std::size_t to : {at - 1, at + 1, at - stride, at + stride}) {
                if (maze[to] == '.') {
                    maze[to] = '#';
                    next.push_back(to);
                }
            }
        }
        reached.swap(next);
        next.clear();
    }
    return std::nullopt;
}

int main() {
    std::ios::sync_with_stdio(false);
    std::ostringstream text;
    text << std::cin.rdbuf();
    std::string maze = std::move(text).str();
    // The edges are wall, so the corners to walk between are one place in.
    std::size_t stride = maze.find('\n') + 1;
    if (stride == 0) return 1;
    if (auto steps = walk(maze, stride, stride + 1, maze.size() - stride - 3))
        std::println("{} steps", *steps);
    else
        std::println("no way through");
}
