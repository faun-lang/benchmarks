// Regex NFA: match generated log lines against a regular expression by stepping a Thompson NFA's set of states over each byte.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    enum { RANGE, SPLIT, JUMP, MATCH } op;
    int a, b;
} Inst;

// .*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+
static const Inst program[] = {
    {SPLIT, 1, 3}, {RANGE, 0, 255}, {JUMP, 0},
    {SPLIT, 4, 8}, {RANGE, 'e', 'e'}, {RANGE, 'r', 'r'}, {RANGE, 'r', 'r'}, {JUMP, 12},
    {RANGE, 'w', 'w'}, {RANGE, 'a', 'a'}, {RANGE, 'r', 'r'}, {RANGE, 'n', 'n'},
    {RANGE, '0', '9'}, {SPLIT, 12, 14},
    {RANGE, ':', ':'},
    {RANGE, 'a', 'z'}, {SPLIT, 15, 17},
    {SPLIT, 18, 21}, {RANGE, 'd', 'd'}, {RANGE, 'x', 'x'}, {JUMP, 23}, {RANGE, 'v', 'v'}, {RANGE, 'k', 'k'},
    {SPLIT, 24, 26}, {RANGE, '0', '9'}, {JUMP, 27}, {RANGE, 'a', 'f'}, {SPLIT, 23, 28},
    {MATCH},
};

enum { STATES = sizeof program / sizeof *program };

static const char *entries[] = {
    "err42:shddx3f", "warn7:qvk0a", "err:shddx3f", "note42:shddx3f",
    "warn13_shddx3f", "err5:shdgl3f", "warn99:vk", "err1:abvkf",
};

// Adds state `s` to the set, following splits and jumps.
static void add(int *set, int *count, int s) {
    Inst inst = program[s];
    if (inst.op == SPLIT) {
        add(set, count, inst.a);
        add(set, count, inst.b);
    } else if (inst.op == JUMP) {
        add(set, count, inst.a);
    } else {
        for (int i = 0; i < *count; i++) {
            if (set[i] == s) return;
        }
        set[(*count)++] = s;
    }
}

static bool matches(const uint8_t *line, size_t length) {
    int current[STATES], next[STATES], count = 0;
    add(current, &count, 0);
    for (size_t i = 0; i < length; i++) {
        int next_count = 0;
        for (int k = 0; k < count; k++) {
            Inst inst = program[current[k]];
            if (inst.op == MATCH) return true;
            if (line[i] >= inst.a && line[i] <= inst.b) add(next, &next_count, current[k] + 1);
        }
        memcpy(current, next, sizeof next);
        count = next_count;
    }
    for (int k = 0; k < count; k++) {
        if (program[current[k]].op == MATCH) return true;
    }
    return false;
}

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

int main(int argc, char **argv) {
    long lines = argc > 1 ? atol(argv[1]) : 1000;
    uint64_t state = 0, matched = 0, sum = 0;
    uint8_t line[64];
    for (long n = 0; n < lines; n++) {
        uint64_t r = next_random(&state);
        for (int i = 0; i < 64; i++) line[i] = 'a' + (r + 7 * i) % 26;
        const char *entry = entries[r >> 8 & 7];
        memcpy(line + (r >> 16) % 32, entry, strlen(entry));
        if (matches(line, 64)) {
            matched++;
            sum += n;
        }
    }
    printf("%llu %llu\n", (unsigned long long)matched, (unsigned long long)sum);
}
