// Particles: drop particles under gravity, bouncing each off the floor.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum { STEPS = 1000 };

typedef struct {
    double x, y, z, vx, vy, vz;
} Particle;

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static double speed(uint64_t bits) {
    return ((double)(bits & 255) - 128) / 16;
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 1000;
    Particle *particles = malloc(n * sizeof *particles);
    for (long i = 0; i < n; i++) {
        uint64_t r = next();
        particles[i] = (Particle){
            (double)(r & 1023), (double)(r >> 10 & 1023), (double)(r >> 20 & 1023),
            speed(r >> 30), speed(r >> 38), speed(r >> 46),
        };
    }

    for (int step = 0; step < STEPS; step++) {
        for (long i = 0; i < n; i++) {
            Particle *p = &particles[i];
            p->vy -= 0.0625;
            p->x += p->vx;
            p->y += p->vy;
            p->z += p->vz;
            if (p->y < 0) {
                p->y = -p->y;
                p->vy = -p->vy;
            }
        }
    }

    long places = 0, speeds = 0;
    for (long i = 0; i < n; i++) {
        Particle p = particles[i];
        places += (long)(p.x * 16) + (long)(p.y * 16) + (long)(p.z * 16);
        speeds += (long)(p.vx * 16) + (long)(p.vy * 16) + (long)(p.vz * 16);
    }
    printf("%ld %ld\n", places, speeds);
    free(particles);
}
