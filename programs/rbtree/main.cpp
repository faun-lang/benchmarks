// Rbtree: insert keys into a left-leaning red-black tree, then count the true values.
#include <algorithm>
#include <cstdint>
#include <memory>
#include <print>
#include <string>

struct Node;
using Tree = std::unique_ptr<Node>;

struct Node {
    int key;
    bool value, red;
    Tree left, right;
};

bool is_red(const Tree& node) { return node && node->red; }

void rotate_left(Tree& node) {
    Tree right = std::move(node->right);
    node->right = std::move(right->left);
    right->red = node->red;
    node->red = true;
    right->left = std::move(node);
    node = std::move(right);
}

void rotate_right(Tree& node) {
    Tree left = std::move(node->left);
    node->left = std::move(left->right);
    left->red = node->red;
    node->red = true;
    left->right = std::move(node);
    node = std::move(left);
}

void insert(Tree& node, int key, bool value) {
    if (!node) {
        node = std::make_unique<Node>(key, value, true);
        return;
    }
    if (key < node->key)
        insert(node->left, key, value);
    else if (key > node->key)
        insert(node->right, key, value);
    else
        node->value = value;

    if (is_red(node->right) && !is_red(node->left)) rotate_left(node);
    if (is_red(node->left) && is_red(node->left->left)) rotate_right(node);
    if (is_red(node->left) && is_red(node->right)) {
        node->red = true;
        node->left->red = node->right->red = false;
    }
}

std::uint64_t count(const Tree& node) {
    return node ? node->value + count(node->left) + count(node->right) : 0;
}

int height(const Tree& node) {
    return node ? 1 + std::max(height(node->left), height(node->right)) : 0;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 1000;
    Tree tree;
    for (int key = n - 1; key >= 0; key--) {
        insert(tree, key, key % 10 == 0);
        tree->red = false;
    }
    std::println("{} {}", count(tree), height(tree));
}
