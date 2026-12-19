// Binary search tree: insert numbers into a tree, and print its size and height.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <iostream>
#include <memory>
#include <print>

// An empty tree is an empty pointer.
template <typename T> struct Node;
template <typename T> using Tree = std::unique_ptr<Node<T>>;

template <typename T> struct Node {
    Tree<T> left, right;
    T item;
};

template <typename T> void insert(Tree<T>& tree, T item) {
    if (!tree) tree = std::make_unique<Node<T>>(nullptr, nullptr, std::move(item));
    else if (item < tree->item) insert(tree->left, std::move(item));
    else if (tree->item < item) insert(tree->right, std::move(item));
}

template <typename T> std::size_t size(const Tree<T>& tree) {
    return tree ? size(tree->left) + 1 + size(tree->right) : 0;
}

template <typename T> std::size_t height(const Tree<T>& tree) {
    return tree ? 1 + std::max(height(tree->left), height(tree->right)) : 0;
}

int main() {
    std::ios::sync_with_stdio(false);
    Tree<std::uint64_t> tree;
    for (std::uint64_t number; std::cin >> number;) insert(tree, number);
    std::println("size {}\nheight {}", size(tree), height(tree));
}
