// Concordance: list the words of a text in alphabetical order, each with the lines it is on.
#include <ctype.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// C has no sorted map, so the program has one of its own, an AVL tree.
typedef struct Node {
    struct Node *left, *right;
    char *word;
    size_t *lines;
    size_t count, capacity;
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

// Adds the line to the word's, unless it is the last of them already.
static Node *add(Node *tree, const char *word, size_t line) {
    if (!tree) {
        tree = malloc(sizeof *tree);
        *tree = (Node){.word = strdup(word), .height = 1};
    }
    int order = strcmp(word, tree->word);
    if (order < 0) {
        tree->left = add(tree->left, word, line);
    } else if (order > 0) {
        tree->right = add(tree->right, word, line);
    } else {
        if (tree->count > 0 && tree->lines[tree->count - 1] == line) return tree;
        if (tree->count == tree->capacity) {
            tree->capacity = tree->capacity ? 2 * tree->capacity : 4;
            tree->lines = realloc(tree->lines, tree->capacity * sizeof *tree->lines);
        }
        tree->lines[tree->count++] = line;
        return tree;
    }
    return balance(tree);
}

static void print(const Node *tree) {
    if (!tree) return;
    print(tree->left);
    printf("%s", tree->word);
    for (size_t i = 0; i < tree->count; i++) printf(" %zu", tree->lines[i]);
    putchar('\n');
    print(tree->right);
}

// How many words there are from `low` up to but not including `high`.
static size_t count_range(const Node *tree, const char *low, const char *high) {
    if (!tree) return 0;
    if (strcmp(tree->word, low) < 0) return count_range(tree->right, low, high);
    if (strcmp(tree->word, high) >= 0) return count_range(tree->left, low, high);
    return count_range(tree->left, low, high) + 1 + count_range(tree->right, low, high);
}

static void free_tree(Node *tree) {
    if (!tree) return;
    free_tree(tree->left);
    free_tree(tree->right);
    free(tree->word);
    free(tree->lines);
    free(tree);
}

// A word is a run of letters, and any character past ASCII is one.
static bool in_word(unsigned char c) { return isalpha(c) || c >= 128; }

int main(void) {
    Node *index = NULL;
    char *text = NULL;
    size_t length = 0;
    for (size_t line = 1; getline(&text, &length, stdin) != -1; line++) {
        char *at = text;
        while (*at) {
            while (*at && !in_word(*at)) at++;
            char *word = at;
            for (; in_word(*at); at++) *at = tolower((unsigned char)*at);
            if (at == word) break;
            char after = *at;
            *at = '\0';
            index = add(index, word, line);
            *at = after;
        }
    }
    free(text);
    print(index);

    size_t most = 0;
    char start[3] = "";
    for (char a = 'a'; a <= 'z'; a++) {
        for (char b = 'a'; b <= 'z'; b++) {
            char low[] = {a, b, '\0'}, high[] = {a, b + 1, '\0'};
            size_t count = count_range(index, low, high);
            if (count > most) {
                most = count;
                strcpy(start, low);
            }
        }
    }
    printf("most start with %s: %zu\n", start, most);
    free_tree(index);
}
