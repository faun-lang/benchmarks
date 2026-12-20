// SAT: decide random 3-SAT instances by DPLL with two watched literals.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// 4.26 clauses a variable, where random 3-SAT is hardest.
enum { VARIABLES = 60, CLAUSES = 256 };

typedef struct {
    int count, capacity;
    int *clauses;
} Watches;

// A literal is twice its variable, plus one if negated. A clause watches its first two.
static int clauses[CLAUSES][3];
static Watches watches[2 * VARIABLES];
static int value[VARIABLES];  // 1 true, -1 false, 0 not yet
static int trail[VARIABLES], assigned, propagated;
static long decisions;

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static int truth(int literal) {
    return literal & 1 ? -value[literal >> 1] : value[literal >> 1];
}

static void assign(int literal) {
    value[literal >> 1] = literal & 1 ? -1 : 1;
    trail[assigned++] = literal;
}

static void watch(int literal, int clause) {
    Watches *w = &watches[literal];
    if (w->count == w->capacity) {
        w->capacity = w->capacity ? 2 * w->capacity : 8;
        w->clauses = realloc(w->clauses, w->capacity * sizeof *w->clauses);
    }
    w->clauses[w->count++] = clause;
}

// Whether the trail's literals imply others without making a clause false.
static bool propagate(void) {
    while (propagated < assigned) {
        int falsified = trail[propagated++] ^ 1;
        Watches *w = &watches[falsified];
        int kept = 0;
        for (int i = 0; i < w->count; i++) {
            int c = w->clauses[i];
            int *literals = clauses[c];
            if (literals[0] == falsified) {
                literals[0] = literals[1];
                literals[1] = falsified;
            }
            if (truth(literals[0]) > 0) {
                w->clauses[kept++] = c;
            } else if (truth(literals[2]) >= 0) {
                literals[1] = literals[2];
                literals[2] = falsified;
                watch(literals[1], c);
            } else if (truth(literals[0]) == 0) {
                w->clauses[kept++] = c;
                assign(literals[0]);
            } else {
                while (i < w->count) w->clauses[kept++] = w->clauses[i++];
                w->count = kept;
                return false;
            }
        }
        w->count = kept;
    }
    return true;
}

static bool solve(void) {
    if (!propagate()) return false;
    int v = 0;
    while (v < VARIABLES && value[v] != 0) v++;
    if (v == VARIABLES) return true;
    decisions++;
    int mark = assigned;
    for (int negated = 0; negated < 2; negated++) {
        assign(2 * v + negated);
        if (solve()) return true;
        while (assigned > mark) value[trail[--assigned] >> 1] = 0;
        propagated = mark;
    }
    return false;
}

static bool repeats(const int *literals, int count, int variable) {
    for (int k = 0; k < count; k++)
        if (literals[k] >> 1 == variable) return true;
    return false;
}

int main(int argc, char **argv) {
    long instances = argc > 1 ? atol(argv[1]) : 1;
    uint64_t state = 0;
    long satisfiable = 0;
    for (long instance = 0; instance < instances; instance++) {
        for (int literal = 0; literal < 2 * VARIABLES; literal++) watches[literal].count = 0;
        for (int c = 0; c < CLAUSES; c++) {
            for (int k = 0; k < 3; k++) {
                uint64_t r = next_random(&state);
                while (repeats(clauses[c], k, (int)(r % VARIABLES))) r = next_random(&state);
                clauses[c][k] = (int)(r % VARIABLES) * 2 + (int)(r >> 63);
            }
            watch(clauses[c][0], c);
            watch(clauses[c][1], c);
        }
        if (solve()) satisfiable++;
        while (assigned > 0) value[trail[--assigned] >> 1] = 0;
        propagated = 0;
    }
    printf("%ld %ld %ld\n", satisfiable, instances - satisfiable, decisions);
}
