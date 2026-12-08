// Particles: move N particles under gravity for 200 steps, bouncing them
// off the floor. The arithmetic is exact, so every language agrees.
// A C translation of Goose's bench/cpp/particles.cpp (Apache-2.0), its
// array of structs updated a component at a time, changed to take its size
// as an argument.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    float x, y, z;
} Vec3;

typedef struct {
    Vec3 pos, vel;
} Particle;

static uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

// A sixteenth of a number from -128 to 127, picked by `bits`.
static float speed(uint64_t bits) {
    return (float)((long long)(bits % 256) - 128) / 16.0f;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: particles PARTICLES\n");
        return 2;
    }
    size_t n = strtoull(argv[1], NULL, 10), room = 0;
    Particle *particles = NULL;
    uint64_t r = 12345;
    for (size_t i = 0; i < n; i++) {
        r = xs_next(r);
        if (i == room) particles = realloc(particles, (room = room ? room * 2 : 16) * sizeof *particles);
        particles[i] = (Particle){
            .pos = {(float)(r % 1024), (float)((r >> 12) % 1024), (float)((r >> 24) % 1024)},
            .vel = {speed(r >> 36), speed(r >> 44), speed(r >> 52)},
        };
    }
    for (int step = 0; step < 200; step++) {
        for (size_t i = 0; i < n; i++) {
            Particle *p = &particles[i];
            p->vel.y += -0.0625f;
            p->pos.x += p->vel.x;
            p->pos.y += p->vel.y;
            p->pos.z += p->vel.z;
            if (p->pos.y < 0.0f) {
                p->pos.y = -p->pos.y;
                p->vel.y = -(p->vel.y * 0.5f);
            }
        }
    }
    long long total = 0;
    for (size_t i = 0; i < n; i++) {
        const Particle *p = &particles[i];
        total += (long long)(p->pos.x * 16.0f) + (long long)(p->pos.y * 16.0f) + (long long)(p->pos.z * 16.0f);
    }
    printf("%zu\n%lld\n", n, total);
    free(particles);
    return 0;
}
