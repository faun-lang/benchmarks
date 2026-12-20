// Aho-Corasick: find every occurrence of many generated patterns in a generated text with one automaton.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LETTERS 8
#define PATTERNS 2000

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    uint64_t state = 0;

    // The trie: node 0 is the root, and a child of 0 means none, since the root is no one's child.
    size_t capacity = PATTERNS * 12 + 1, nodes = 1;
    uint32_t *next = calloc(capacity * LETTERS, sizeof *next);
    uint32_t *ending = malloc(PATTERNS * sizeof *ending);
    uint64_t *outputs = calloc(capacity, sizeof *outputs);
    for (size_t p = 0; p < PATTERNS; p++) {
        size_t length = 4 + next_random(&state) % 8;
        uint32_t node = 0;
        for (size_t i = 0; i < length; i++) {
            uint32_t *child = &next[node * LETTERS + next_random(&state) % LETTERS];
            if (*child == 0) *child = nodes++;
            node = *child;
        }
        ending[p] = node;
        outputs[node]++;
    }

    // Breadth first, so a node's failure is settled before its children's;
    // a missing child becomes the failure's child, which makes `next` a complete automaton.
    uint32_t *fail = calloc(nodes, sizeof *fail), *queue = malloc(nodes * sizeof *queue);
    size_t head = 0, tail = 0;
    for (size_t c = 0; c < LETTERS; c++)
        if (next[c] != 0) queue[tail++] = next[c];
    while (head < tail) {
        uint32_t node = queue[head++];
        outputs[node] += outputs[fail[node]];
        for (size_t c = 0; c < LETTERS; c++) {
            uint32_t *child = &next[node * LETTERS + c], by_fail = next[fail[node] * LETTERS + c];
            if (*child == 0) {
                *child = by_fail;
            } else {
                fail[*child] = by_fail;
                queue[tail++] = *child;
            }
        }
    }

    uint8_t *text = malloc(n + 8);
    for (size_t at = 0; at < n; at += 8) {
        uint64_t r = next_random(&state);
        for (int i = 0; i < 8; i++) text[at + i] = r >> 8 * i & 7;
    }

    uint64_t matches = 0, *visits = calloc(nodes, sizeof *visits);
    uint32_t node = 0;
    for (size_t i = 0; i < n; i++) {
        node = next[node * LETTERS + text[i]];
        matches += outputs[node];
        visits[node]++;
    }

    // Each visit to a node is a visit to every node on its failure chain; deepest first.
    for (size_t i = tail; i-- > 0;) visits[fail[queue[i]]] += visits[queue[i]];
    uint64_t checksum = 0;
    for (size_t p = 0; p < PATTERNS; p++) checksum = checksum * 31 + visits[ending[p]];
    printf("%llu\n%llu\n", (unsigned long long)matches, (unsigned long long)checksum);
    free(next);
    free(ending);
    free(outputs);
    free(fail);
    free(queue);
    free(text);
    free(visits);
}
