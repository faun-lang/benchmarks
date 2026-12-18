// Perfect tree: build a perfect binary tree, and count its nodes.
#include <cstdint>
#include <cstdlib>
#include <memory>
#include <print>

// A leaf is an empty pointer.
struct Node;
using Tree = std::unique_ptr<Node>;

struct Node {
    Tree left, right;
};

Tree new_tree(unsigned depth) {
    if (depth == 0) return nullptr;
    return std::make_unique<Node>(new_tree(depth - 1), new_tree(depth - 1));
}

// Every node, the leaves among them.
std::uint64_t len(const Tree& tree) {
    return tree ? 1 + len(tree->left) + len(tree->right) : 1;
}

int main(int argc, char** argv) {
    unsigned depth = argc > 1 ? std::atoi(argv[1]) : 10;
    Tree tree = new_tree(depth);
    std::println("Depth {}: {} nodes", depth, len(tree));
}
