// Particles: move N particles under gravity for 200 steps, bouncing them
// off the floor. The arithmetic is exact, so every language agrees.
// Goose's bench/cpp/particles.cpp, VARIANT 2, in C (Apache-2.0): see the suite's README for what differs.
// A float kernel over particles: see bench/goose/particles.goose. All the
// arithmetic is exact in binary32, so every row must produce a bit-identical
// checksum however the backend reassociates.
//   array of structs with a whole-vector add, mirroring the elementwise style
//   of particles.goose so the two languages can be compared at the same
//   expression shape.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static inline uint64_t xs_next(uint64_t x) {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    return x;
}

static inline uint64_t xs_mod(uint64_t x, uint64_t k) { return x % k; }

static inline void emit(long long v) { printf("%lld\n", v); }

static const int STEPS = 200;

int main(int argc, char **argv) {
    char *end;
    long long n = argc > 1 ? strtoll(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: particles SIZE\n");
        return 2;
    }
    uint64_t r = 12345;
    typedef struct { float x, y, z; } F3;
    typedef struct { F3 pos, vel; } P;
    static const F3 G = { 0.0f, -0.0625f, 0.0f };
    P *ps = malloc((size_t)n * sizeof *ps);
    size_t ps_size = 0;
    for (long long i = 0; i < n; i++) {
        r = xs_next(r);
        P p;
        p.pos.x = (float)xs_mod(r, 1024);
        p.pos.y = (float)xs_mod(r >> 12, 1024);
        p.pos.z = (float)xs_mod(r >> 24, 1024);
        p.vel.x = (float)((double)((long long)xs_mod(r >> 36, 256) - 128) / 16.0);
        p.vel.y = (float)((double)((long long)xs_mod(r >> 44, 256) - 128) / 16.0);
        p.vel.z = (float)((double)((long long)xs_mod(r >> 52, 256) - 128) / 16.0);
        ps[ps_size++] = p;
    }
    for (int s = 0; s < STEPS; s++) {
        for (size_t i = 0; i < ps_size; i++) {
            P *p = &ps[i];
            p->vel.x += G.x; p->vel.y += G.y; p->vel.z += G.z;
            p->pos.x += p->vel.x; p->pos.y += p->vel.y; p->pos.z += p->vel.z;
            if (p->pos.y < 0.0f) { p->pos.y = -p->pos.y; p->vel.y = -(p->vel.y * 0.5f); }
        }
    }
    long long total = 0;
    for (size_t i = 0; i < ps_size; i++) {
        const P *p = &ps[i];
        total += (long long)(p->pos.x * 16.0f) + (long long)(p->pos.y * 16.0f) + (long long)(p->pos.z * 16.0f);
    }
    emit(n);
    emit(total);
    free(ps);
    return 0;
}
