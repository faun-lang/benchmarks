// CD: detect aircraft that come within a mile of each other, testing only those that share a voxel.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define FRAMES 100
#define WIDTH 1000.0
#define HEIGHT 10.0

typedef struct {
    double x, y, z;
} Vector;

typedef struct {
    Vector position, velocity;
} Aircraft;

typedef struct {
    Vector from, to;
} Motion;

// A voxel's motions, by number. A slot with no motions is empty.
typedef struct {
    int64_t x, y;
    size_t count, capacity;
    size_t *motions;
} Slot;

typedef struct {
    Slot *slots;
    size_t capacity, used;
} Map;

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static double uniform(void) { return (double)(next() >> 11) / 9007199254740992.0; }

// Move along one axis, bouncing off the walls at 0 and `limit`.
static void fly(double *position, double *velocity, double limit) {
    *position += *velocity;
    if (*position < 0) {
        *position = -*position;
        *velocity = -*velocity;
    } else if (*position > limit) {
        *position = limit - (*position - limit);
        *velocity = -*velocity;
    }
}

static Slot *slot_of(const Map *map, int64_t x, int64_t y) {
    uint64_t key = (uint64_t)x << 32 ^ (uint32_t)y;
    key = (key ^ key >> 30) * 0xbf58476d1ce4e5b9;
    key = (key ^ key >> 27) * 0x94d049bb133111eb;
    key ^= key >> 31;
    size_t mask = map->capacity - 1;
    for (size_t i = key & mask;; i = (i + 1) & mask) {
        Slot *slot = &map->slots[i];
        if (slot->count == 0 || (slot->x == x && slot->y == y)) return slot;
    }
}

static void put(Map *map, int64_t x, int64_t y, size_t motion) {
    if (map->used * 10 >= map->capacity * 7) {
        Map old = *map;
        map->capacity *= 2;
        map->slots = calloc(map->capacity, sizeof(Slot));
        for (size_t i = 0; i < old.capacity; i++) {
            if (old.slots[i].count) *slot_of(map, old.slots[i].x, old.slots[i].y) = old.slots[i];
        }
        free(old.slots);
    }
    Slot *slot = slot_of(map, x, y);
    if (slot->count == 0) {
        *slot = (Slot){x, y, 0, 0, NULL};
        map->used++;
    }
    if (slot->count == slot->capacity) {
        slot->capacity = slot->capacity ? 2 * slot->capacity : 4;
        slot->motions = realloc(slot->motions, slot->capacity * sizeof(size_t));
    }
    slot->motions[slot->count++] = motion;
}

// The times from 0 to 1 at which a point moving from `from` by `by` is
// between `low` and `high`, as the first and last; empty if first > last.
static void between(double low, double high, double from, double by, double *first, double *last) {
    if (by == 0) {
        *first = low <= from && from <= high ? 0 : 1;
        *last = low <= from && from <= high ? 1 : 0;
        return;
    }
    double a = (low - from) / by, b = (high - from) / by;
    *first = a < b ? a : b;
    *last = a < b ? b : a;
}

// Whether the motion passes within half a mile of voxel (x, y), seen from above.
static int touches(const Motion *m, int64_t x, int64_t y) {
    double first_x, last_x, first_y, last_y;
    between((double)(2 * x) - 0.5, (double)(2 * x) + 2.5, m->from.x, m->to.x - m->from.x, &first_x, &last_x);
    between((double)(2 * y) - 0.5, (double)(2 * y) + 2.5, m->from.y, m->to.y - m->from.y, &first_y, &last_y);
    return fmax(0, fmax(first_x, first_y)) <= fmin(1, fmin(last_x, last_y));
}

// Whether the two aircraft come within a mile of each other during their motions.
static int collide(const Motion *a, const Motion *b) {
    Vector p = {b->from.x - a->from.x, b->from.y - a->from.y, b->from.z - a->from.z};
    Vector w = {(b->to.x - b->from.x) - (a->to.x - a->from.x), (b->to.y - b->from.y) - (a->to.y - a->from.y),
                (b->to.z - b->from.z) - (a->to.z - a->from.z)};
    double qa = w.x * w.x + w.y * w.y + w.z * w.z;
    double qb = 2 * (p.x * w.x + p.y * w.y + p.z * w.z);
    double qc = p.x * p.x + p.y * p.y + p.z * p.z - 1;
    if (qa == 0) return qc <= 0;
    double discriminant = qb * qb - 4 * qa * qc;
    if (discriminant < 0) return 0;
    double root = sqrt(discriminant);
    return (-qb - root) / (2 * qa) <= 1 && (-qb + root) / (2 * qa) >= 0;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    double depth = (double)n / 50;
    Aircraft *aircraft = malloc(n * sizeof(Aircraft));
    for (size_t i = 0; i < n; i++) {
        aircraft[i].position.x = uniform() * WIDTH;
        aircraft[i].position.y = uniform() * depth;
        aircraft[i].position.z = uniform() * HEIGHT;
        aircraft[i].velocity.x = uniform() * 2 - 1;
        aircraft[i].velocity.y = uniform() * 2 - 1;
        aircraft[i].velocity.z = uniform() * 0.2 - 0.1;
    }
    Motion *motions = malloc(n * sizeof(Motion));
    uint64_t entries = 0, pairs = 0, collisions = 0;
    for (int frame = 0; frame < FRAMES; frame++) {
        for (size_t i = 0; i < n; i++) {
            Aircraft *a = &aircraft[i];
            motions[i].from = a->position;
            fly(&a->position.x, &a->velocity.x, WIDTH);
            fly(&a->position.y, &a->velocity.y, depth);
            fly(&a->position.z, &a->velocity.z, HEIGHT);
            motions[i].to = a->position;
        }

        Map voxels = {calloc(16, sizeof(Slot)), 16, 0};
        for (size_t i = 0; i < n; i++) {
            Motion *m = &motions[i];
            int64_t x0 = floor((fmin(m->from.x, m->to.x) - 0.5) / 2), x1 = floor((fmax(m->from.x, m->to.x) + 0.5) / 2);
            int64_t y0 = floor((fmin(m->from.y, m->to.y) - 0.5) / 2), y1 = floor((fmax(m->from.y, m->to.y) + 0.5) / 2);
            for (int64_t x = x0; x <= x1; x++) {
                for (int64_t y = y0; y <= y1; y++) {
                    if (touches(m, x, y)) put(&voxels, x, y, i);
                }
            }
        }

        for (size_t s = 0; s < voxels.capacity; s++) {
            Slot *slot = &voxels.slots[s];
            entries += slot->count;
            for (size_t i = 0; i < slot->count; i++) {
                for (size_t j = i + 1; j < slot->count; j++) {
                    pairs++;
                    collisions += collide(&motions[slot->motions[i]], &motions[slot->motions[j]]);
                }
            }
            free(slot->motions);
        }
        free(voxels.slots);
    }
    printf("%llu %llu %llu\n", (unsigned long long)entries, (unsigned long long)pairs, (unsigned long long)collisions);
    free(motions);
    free(aircraft);
}
