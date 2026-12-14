// Towers: solve the towers of Hanoi for 13 disks, each disk a linked node, as many times as asked.
// A C translation of Are We Fast Yet's benchmarks/C++/src/towers.h (MIT), changed to take its number of iterations as an argument and to build and move the tower on other piles in each run.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct TowersDisk {
    int32_t size;
    struct TowersDisk *next;
} TowersDisk;

typedef struct {
    TowersDisk *piles[3];
    int32_t moves_done;
} Towers;

static TowersDisk *new_disk(int32_t size) {
    TowersDisk *disk = malloc(sizeof *disk);
    *disk = (TowersDisk){.size = size};
    return disk;
}

static void delete_disks(TowersDisk *disk) {
    while (disk) {
        TowersDisk *next = disk->next;
        free(disk);
        disk = next;
    }
}

static void push_disk(Towers *t, TowersDisk *disk, int32_t pile) {
    TowersDisk *top = t->piles[pile];
    if (top != NULL && disk->size >= top->size) {
        fprintf(stderr, "Cannot put a big disk on a smaller one\n");
        exit(1);
    }
    disk->next = top;
    t->piles[pile] = disk;
}

static TowersDisk *pop_disk_from(Towers *t, int32_t pile) {
    TowersDisk *top = t->piles[pile];
    if (top == NULL) {
        fprintf(stderr, "Attempting to remove a disk from an empty pile\n");
        exit(1);
    }
    t->piles[pile] = top->next;
    top->next = NULL;
    return top;
}

static void move_top_disk(Towers *t, int32_t from_pile, int32_t to_pile) {
    push_disk(t, pop_disk_from(t, from_pile), to_pile);
    t->moves_done += 1;
}

static void build_tower_at(Towers *t, int32_t pile, int32_t disks) {
    for (int32_t i = disks; i >= 0; i -= 1) push_disk(t, new_disk(i), pile);
}

static void move_disks(Towers *t, int32_t disks, int32_t from_pile, int32_t to_pile) {
    if (disks == 1) {
        move_top_disk(t, from_pile, to_pile);
    } else {
        int32_t other_pile = (3 - from_pile) - to_pile;
        move_disks(t, disks - 1, from_pile, other_pile);
        move_top_disk(t, from_pile, to_pile);
        move_disks(t, disks - 1, other_pile, to_pile);
    }
}

// Which piles the tower is built on and moved to turns with each run, so
// that no two runs are alike.
static int32_t benchmark(Towers *t, int64_t run) {
    int32_t from_pile = run % 3;
    int32_t to_pile = (run + 1) % 3;
    *t = (Towers){0};
    build_tower_at(t, from_pile, 13);
    t->moves_done = 0;
    move_disks(t, 13, from_pile, to_pile);
    for (int32_t pile = 0; pile < 3; pile += 1) delete_disks(t->piles[pile]);
    return t->moves_done;
}

static bool verify_result(int32_t result) { return result == 8191; }

int main(int argc, char **argv) {
    char *end;
    int64_t iterations = argc > 1 ? strtoll(argv[1], &end, 10) : 0;
    if (iterations <= 0 || *end != '\0') {
        fprintf(stderr, "usage: towers ITERATIONS\n");
        return 2;
    }
    Towers towers;
    int64_t total = 0;
    for (int64_t run = 0; run < iterations; run += 1) {
        int32_t result = benchmark(&towers, run);
        if (!verify_result(result)) {
            printf("Benchmark failed with incorrect result\n");
            return 1;
        }
        total += result;
    }
    printf("ok\n%lld\n", (long long)total);
    return 0;
}
