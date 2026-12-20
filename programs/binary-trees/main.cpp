// Binary trees: build perfect binary trees and count their nodes.
#include <algorithm>
#include <cstdint>
#include <memory>
#include <print>
#include <string>

struct Node {
    std::unique_ptr<Node> left, right;
};

std::unique_ptr<Node> tree(int depth) {
    if (depth == 0) return std::make_unique<Node>();
    return std::make_unique<Node>(tree(depth - 1), tree(depth - 1));
}

std::uint64_t count(const Node& node) {
    return node.left ? 1 + count(*node.left) + count(*node.right) : 1;
}

int main(int argc, char** argv) {
    int min_depth = 4;
    int max_depth = std::max(argc > 1 ? std::stoi(argv[1]) : 10, min_depth + 2);

    std::println("stretch tree of depth {}\t check: {}", max_depth + 1, count(*tree(max_depth + 1)));

    auto long_lived = tree(max_depth);
    for (int depth = min_depth; depth <= max_depth; depth += 2) {
        std::uint64_t trees = std::uint64_t{1} << (max_depth - depth + min_depth);
        std::uint64_t nodes = 0;
        for (std::uint64_t i = 0; i < trees; i++) nodes += count(*tree(depth));
        std::println("{}\t trees of depth {}\t check: {}", trees, depth, nodes);
    }
    std::println("long lived tree of depth {}\t check: {}", max_depth, count(*long_lived));
}
