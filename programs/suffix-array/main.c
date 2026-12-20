// Suffix array: sort the suffixes of a generated text by prefix doubling, then find their common prefixes by Kasai's algorithm.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Now and then a letter, and otherwise a copy of a stretch of the text so far.
static uint8_t *generate(size_t length) {
    uint8_t *text = malloc(length + 64);
    uint64_t state = 0;
    for (size_t at = 0; at < length;) {
        uint64_t r = next_random(&state);
        if (at < 64 || r % 4 == 0) {
            text[at++] = 'a' + r / 4 % 4;
        } else {
            size_t count = 8 + r / 16 % 56, from = (r >> 32) % at;
            for (size_t i = 0; i < count; i++) text[at++] = text[from + i];
        }
    }
    return text;
}

// Sorts `order` stably by rank into `sa`; ranks are below `classes`.
static void sort_by_rank(const uint32_t *order, const uint32_t *rank, size_t n, size_t classes,
                         uint32_t *count, uint32_t *sa) {
    memset(count, 0, classes * sizeof *count);
    for (size_t i = 0; i < n; i++) count[rank[i]]++;
    for (size_t c = 1; c < classes; c++) count[c] += count[c - 1];
    for (size_t j = n; j-- > 0;) sa[--count[rank[order[j]]]] = order[j];
}

// Ranks count from 1, and a position past the end ranks 0.
static uint32_t *suffix_array(const uint8_t *text, size_t n) {
    uint32_t *sa = malloc(n * sizeof *sa), *order = malloc(n * sizeof *order);
    uint32_t *rank = malloc(n * sizeof *rank), *next = malloc(n * sizeof *next);
    uint32_t *count = malloc((n > 255 ? n + 1 : 256) * sizeof *count);
    for (size_t i = 0; i < n; i++) {
        order[i] = i;
        rank[i] = text[i];
    }
    sort_by_rank(order, rank, n, 256, count, sa);
    for (size_t k = 1;; k *= 2) {
        // By the rank k further on: those past the end first, then in the order of sa.
        size_t m = 0;
        for (size_t i = n > k ? n - k : 0; i < n; i++) order[m++] = i;
        for (size_t j = 0; j < n; j++)
            if (sa[j] >= k) order[m++] = sa[j] - k;
        sort_by_rank(order, rank, n, rank[sa[n - 1]] + 1, count, sa);
        next[sa[0]] = 1;
        for (size_t j = 1; j < n; j++) {
            uint32_t a = sa[j - 1], b = sa[j];
            uint32_t a_after = a + k < n ? rank[a + k] : 0, b_after = b + k < n ? rank[b + k] : 0;
            next[b] = next[a] + (rank[a] != rank[b] || a_after != b_after);
        }
        uint32_t *swap = rank;
        rank = next;
        next = swap;
        if (rank[sa[n - 1]] == n) break;
    }
    free(order);
    free(rank);
    free(next);
    free(count);
    return sa;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    uint8_t *text = generate(n);
    uint32_t *sa = suffix_array(text, n);

    uint32_t *rank = malloc(n * sizeof *rank);
    for (size_t r = 0; r < n; r++) rank[sa[r]] = r;
    uint64_t sum = 0, largest = 0;
    size_t h = 0;
    for (size_t i = 0; i < n; i++) {
        if (rank[i] == 0) {
            h = 0;
            continue;
        }
        size_t j = sa[rank[i] - 1];
        while (i + h < n && j + h < n && text[i + h] == text[j + h]) h++;
        sum += h;
        if (h > largest) largest = h;
        if (h > 0) h--;
    }

    uint64_t checksum = 0xcbf29ce484222325;
    for (size_t r = 0; r < n; r++) checksum = (checksum ^ sa[r]) * 0x100000001b3;
    printf("%llu %llu\n%llu\n", (unsigned long long)sum, (unsigned long long)largest,
           (unsigned long long)checksum);
    free(text);
    free(sa);
    free(rank);
}
