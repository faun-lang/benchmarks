// Invert tree: build a perfect binary tree, invert a copy of it twice, and
// check that it is the original again.
#include <cstdint>
#include <cstdlib>
#include <memory>
#include <print>
#include <utility>

// A leaf is an empty pointer.
struct Node;
using Tree = std::unique_ptr<Node>;

struct Node {
    Tree left, right;
    std::uint64_t n;
};

// Its nodes numbered from n as a heap numbers them, so no two subtrees are equal.
Tree new_tree(unsigned depth, std::uint64_t n) {
    if (depth == 0) return nullptr;
    return std::make_unique<Node>(new_tree(depth - 1, 2 * n), new_tree(depth - 1, 2 * n + 1), n);
}

Tree copy(const Tree& tree) {
    if (!tree) return nullptr;
    return std::make_unique<Node>(copy(tree->left), copy(tree->right), tree->n);
}

void invert(const Tree& tree) {
    if (!tree) return;
    std::swap(tree->left, tree->right);
    invert(tree->left);
    invert(tree->right);
}

bool equal(const Tree& a, const Tree& b) {
    if (!a || !b) return a == b;
    return a->n == b->n && equal(a->left, b->left) && equal(a->right, b->right);
}

// Every node, the leaves among them.
std::uint64_t len(const Tree& tree) {
    return tree ? 1 + len(tree->left) + len(tree->right) : 1;
}

int main(int argc, char** argv) {
    unsigned depth = argc > 1 ? std::atoi(argv[1]) : 10;
    Tree tree = new_tree(depth, 1);
    Tree back = copy(tree);
    invert(back);
    invert(back);
    std::println("Depth {}: {} nodes, inverted twice is the same: {}", depth, len(tree),
                 equal(tree, back) ? "True" : "False");
}
