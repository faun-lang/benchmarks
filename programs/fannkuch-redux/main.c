// Fannkuch-redux: count the flips of every permutation's front until 0 comes first.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int flips(int *perm, const int *order, int n) {
    memcpy(perm, order, n * sizeof *perm);
    int flips = 0;
    for (int first; (first = perm[0]) != 0; flips++) {
        for (int i = 0, j = first; i < j; i++, j--) {
            int t = perm[i];
            perm[i] = perm[j];
            perm[j] = t;
        }
    }
    return flips;
}

// Turn the first i + 1 elements left by one, for the shortest prefix that
// has not yet been turned i + 1 times. Returns 0 after the last permutation.
static int next_permutation(int *order, int *turns, int n) {
    for (int i = 1; i < n; i++) {
        int first = order[0];
        memmove(order, order + 1, i * sizeof *order);
        order[i] = first;
        if (++turns[i] <= i) return 1;
        turns[i] = 0;
    }
    return 0;
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 7;
    int order[n], turns[n], perm[n];
    for (int i = 0; i < n; i++) {
        order[i] = i;
        turns[i] = 0;
    }
    int checksum = 0, max_flips = 0;
    for (long index = 0;; index++) {
        int count = flips(perm, order, n);
        checksum += index % 2 == 0 ? count : -count;
        if (count > max_flips) max_flips = count;
        if (!next_permutation(order, turns, n)) break;
    }
    printf("%d\nPfannkuchen(%d) = %d\n", checksum, n, max_flips);
}
