// Rbtree: insert keys into a left-leaning red-black tree, then count the true values.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    int key;
    bool value, red;
    struct Node *left, *right;
} Node;

static bool is_red(const Node *node) { return node && node->red; }

static Node *rotate_left(Node *node) {
    Node *right = node->right;
    node->right = right->left;
    right->left = node;
    right->red = node->red;
    node->red = true;
    return right;
}

static Node *rotate_right(Node *node) {
    Node *left = node->left;
    node->left = left->right;
    left->right = node;
    left->red = node->red;
    node->red = true;
    return left;
}

static Node *insert(Node *node, int key, bool value) {
    if (!node) {
        node = malloc(sizeof *node);
        *node = (Node){key, value, true, NULL, NULL};
        return node;
    }
    if (key < node->key)
        node->left = insert(node->left, key, value);
    else if (key > node->key)
        node->right = insert(node->right, key, value);
    else
        node->value = value;

    if (is_red(node->right) && !is_red(node->left)) node = rotate_left(node);
    if (is_red(node->left) && is_red(node->left->left)) node = rotate_right(node);
    if (is_red(node->left) && is_red(node->right)) {
        node->red = true;
        node->left->red = node->right->red = false;
    }
    return node;
}

static long count(const Node *node) {
    if (!node) return 0;
    return node->value + count(node->left) + count(node->right);
}

static int height(const Node *node) {
    if (!node) return 0;
    int left = height(node->left), right = height(node->right);
    return 1 + (left > right ? left : right);
}

static void free_tree(Node *node) {
    if (!node) return;
    free_tree(node->left);
    free_tree(node->right);
    free(node);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1000;
    Node *tree = NULL;
    for (int key = n - 1; key >= 0; key--) {
        tree = insert(tree, key, key % 10 == 0);
        tree->red = false;
    }
    printf("%ld %d\n", count(tree), height(tree));
    free_tree(tree);
}
