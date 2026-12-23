// Timers: fire the earliest of many timers and set it again, over and over, putting off others as it goes.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

#define TASKS 50000

typedef struct {
    uint64_t time, task;
} Timer;

// By time, and then by task.
static int compare(Timer a, Timer b) {
    if (a.time != b.time) return a.time < b.time ? -1 : 1;
    return (a.task > b.task) - (a.task < b.task);
}

// C has no sorted map, so the program has one of its own, an AVL tree.
typedef struct Node {
    struct Node *left, *right;
    Timer timer;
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

static Node *insert(Node *tree, Timer timer) {
    if (!tree) {
        tree = malloc(sizeof *tree);
        *tree = (Node){.timer = timer, .height = 1};
        return tree;
    }
    int order = compare(timer, tree->timer);
    if (order < 0) {
        tree->left = insert(tree->left, timer);
    } else if (order > 0) {
        tree->right = insert(tree->right, timer);
    } else {
        return tree;
    }
    return balance(tree);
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

static Node *delete(Node *tree, Timer timer) {
    if (!tree) return NULL;
    int order = compare(timer, tree->timer);
    if (order < 0) {
        tree->left = delete(tree->left, timer);
    } else if (order > 0) {
        tree->right = delete(tree->right, timer);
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
    static uint64_t due[TASKS];
    Node *timers = NULL;
    for (uint64_t task = 0; task < TASKS; task++) {
        due[task] = mix(task) % 1000000;
        timers = insert(timers, (Timer){due[task], task});
    }

    uint64_t now = 0, checksum = 0;
    for (uint64_t j = 0; j < n; j++) {
        Node *first;
        timers = take_first(timers, &first);
        uint64_t task = first->timer.task;
        now = first->timer.time;
        free(first);
        checksum = checksum * 31 + task;
        due[task] = now + mix(TASKS + 2 * j) % 1000000 + 1;
        timers = insert(timers, (Timer){due[task], task});

        uint64_t s = mix(TASKS + 1 + 2 * j);
        task = (s >> 32) % TASKS;
        timers = delete(timers, (Timer){due[task], task});
        due[task] = now + s % 1000000 + 1;
        timers = insert(timers, (Timer){due[task], task});
    }
    printf("%" PRIu64 " %" PRIu64 "\n", now, checksum);
    free_tree(timers);
}
