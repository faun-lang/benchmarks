// Merge sort: sort a linked list of random numbers by merging sorted halves.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    uint32_t value;
    struct Node *next;
} Node;

static Node *merge(Node *left, Node *right) {
    Node *head = NULL, **tail = &head;
    while (left && right) {
        if (left->value <= right->value) {
            *tail = left;
            left = left->next;
        } else {
            *tail = right;
            right = right->next;
        }
        tail = &(*tail)->next;
    }
    *tail = left ? left : right;
    return head;
}

static Node *sort(Node *list, long length) {
    if (length < 2) return list;
    Node *last = list;
    for (long i = 1; i < length / 2; i++) last = last->next;
    Node *right = last->next;
    last->next = NULL;
    return merge(sort(list, length / 2), sort(right, length - length / 2));
}

int main(int argc, char **argv) {
    long length = argc > 1 ? atol(argv[1]) : 1000;
    Node *list = NULL;
    uint32_t random = 1;
    for (long i = 0; i < length; i++) {
        random = random * 22695477 + 1;
        Node *node = malloc(sizeof *node);
        node->value = random;
        node->next = list;
        list = node;
    }
    list = sort(list, length);
    uint32_t smallest = list->value, middle = 0, largest = 0;
    for (long i = 0; list; i++) {
        if (i == length / 2) middle = list->value;
        largest = list->value;
        Node *next = list->next;
        free(list);
        list = next;
    }
    printf("%u %u %u\n", smallest, middle, largest);
}
