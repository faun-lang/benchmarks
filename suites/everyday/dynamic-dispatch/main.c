// Dynamic dispatch: send numbers through stages known only at run time.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    uint64_t (*apply)(uint64_t value, uint64_t n);
    uint64_t n;
} Stage;

static uint64_t add(uint64_t value, uint64_t n) { return value + n; }
static uint64_t multiply(uint64_t value, uint64_t n) { return value * n; }
static uint64_t xor(uint64_t value, uint64_t n) { return value ^ n; }
static uint64_t remainder_of(uint64_t value, uint64_t n) { return value % n; }

static Stage parse(const char *name, uint64_t n) {
    if (!strcmp(name, "add")) return (Stage){add, n};
    if (!strcmp(name, "multiply")) return (Stage){multiply, n};
    if (!strcmp(name, "xor")) return (Stage){xor, n};
    if (!strcmp(name, "remainder")) return (Stage){remainder_of, n};
    fprintf(stderr, "unknown stage: %s\n", name);
    exit(1);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: dynamic-dispatch COUNT < STAGES\n");
        return 2;
    }
    uint64_t count = strtoull(argv[1], NULL, 10), n;
    Stage *stages = NULL;
    size_t length = 0;
    char name[16];
    while (scanf("%15s %" SCNu64, name, &n) == 2) {
        stages = realloc(stages, (length + 1) * sizeof *stages);
        stages[length++] = parse(name, n);
    }

    uint64_t sum = 0;
    for (uint64_t number = 0; number < count; number++) {
        uint64_t value = number;
        for (size_t i = 0; i < length; i++) value = stages[i].apply(value, stages[i].n);
        sum += value;
    }
    printf("%" PRIu64 "\n", sum);
    free(stages);
    return 0;
}
