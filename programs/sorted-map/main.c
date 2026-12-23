// Sorted map: insert, look up, visit in ranges and remove keys in a map that keeps them in order.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

// C has no sorted map, so the program has one of its own, an AVL tree.
typedef struct Node {
    struct Node *left, *right;
    uint64_t key, value;
    int height;
} Node;

static int height(const Node *tree) { return tree ? tree->height : 0; }

static void set_height(Node *node) {
    int left = height(node->left), right = height(node->right);
    node->height = 1 + (left > right ? left : right);
}

static Node *rotate_left(Node *node) {
    Node *right = node->right;
    node->right = right->left;
    right->left = node;
    set_height(node);
    set_height(right);
    return right;
}

static Node *rotate_right(Node *node) {
    Node *left = node->left;
    node->left = left->right;
    left->right = node;
    set_height(node);
    set_height(left);
    return left;
}

// Restores the balance of a node whose sides differ in height by two at most.
static Node *balance(Node *node) {
    if (height(node->left) > height(node->right) + 1) {
        if (height(node->left->left) < height(node->left->right)) node->left = rotate_left(node->left);
        return rotate_right(node);
    }
    if (height(node->right) > height(node->left) + 1) {
        if (height(node->right->right) < height(node->right->left)) node->right = rotate_right(node->right);
        return rotate_left(node);
    }
    set_height(node);
    return node;
}

static Node *insert(Node *tree, uint64_t key, uint64_t value) {
    if (!tree) {
        tree = malloc(sizeof *tree);
        *tree = (Node){.key = key, .value = value, .height = 1};
        return tree;
    }
    if (key < tree->key) {
        tree->left = insert(tree->left, key, value);
    } else if (key > tree->key) {
        tree->right = insert(tree->right, key, value);
    } else {
        tree->value = value;
        return tree;
    }
    return balance(tree);
}

static const Node *find(const Node *tree, uint64_t key) {
    while (tree && tree->key != key) tree = key < tree->key ? tree->left : tree->right;
    return tree;
}

// Takes the first node out of a tree that has one, and returns the rest.
static Node *take_first(Node *tree, Node **first) {
    if (!tree->left) {
        *first = tree;
        return tree->right;
    }
    tree->left = take_first(tree->left, first);
    return balance(tree);
}

static Node *delete(Node *tree, uint64_t key) {
    if (!tree) return NULL;
    if (key < tree->key) {
        tree->left = delete(tree->left, key);
    } else if (key > tree->key) {
        tree->right = delete(tree->right, key);
    } else {
        Node *left = tree->left, *right = tree->right;
        free(tree);
        if (!right) return left;
        right = take_first(right, &tree);
        tree->left = left;
        tree->right = right;
    }
    return balance(tree);
}

typedef struct {
    uint64_t count, sum;
} Total;

// Adds up the values of the keys from `low` up to but not including `high`.
static void add_range(const Node *tree, uint64_t low, uint64_t high, Total *total) {
    if (!tree) return;
    if (tree->key > low) add_range(tree->left, low, high, total);
    if (tree->key >= low && tree->key < high) {
        total->count++;
        total->sum += tree->value;
    }
    if (tree->key < high) add_range(tree->right, low, high, total);
}

static void walk(const Node *tree, Total *total) {
    if (!tree) return;
    walk(tree->left, total);
    total->count++;
    total->sum = total->sum * 31 + tree->value;
    walk(tree->right, total);
}

static void free_tree(Node *tree) {
    if (!tree) return;
    free_tree(tree->left);
    free_tree(tree->right);
    free(tree);
}

static uint64_t mix(uint64_t i) {
    uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char **argv) {
    uint64_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    Node *map = NULL;
    for (uint64_t i = 0; i < n; i++) map = insert(map, mix(i), i);

    for (uint64_t j = 0; j < n; j++) {
        map = delete(map, mix(mix(3 * n + j) % n));
        map = insert(map, mix(n + j), n + j);
    }

    Total found = {0};
    for (uint64_t j = 0; j < n; j++) {
        const Node *node = find(map, mix(mix(4 * n + j) % (3 * n)));
        if (node) {
            found.count++;
            found.sum += node->value;
        }
    }
    printf("found %" PRIu64 " %" PRIu64 "\n", found.count, found.sum);

    uint64_t width = UINT64_MAX / n * 10;
    Total in_ranges = {0};
    for (uint64_t j = 0; j < n / 4; j++) {
        uint64_t low = mix(5 * n + j) % (UINT64_MAX - width);
        add_range(map, low, low + width, &in_ranges);
    }
    printf("in ranges %" PRIu64 " %" PRIu64 "\n", in_ranges.count, in_ranges.sum);

    Total walked = {0};
    for (int i = 0; i < 10; i++) walk(map, &walked);
    printf("walked %" PRIu64 " %" PRIu64 "\n", walked.count / 10, walked.sum);
    free_tree(map);
}
