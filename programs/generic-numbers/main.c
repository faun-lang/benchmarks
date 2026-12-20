// Generic numbers: one polynomial evaluator used with integers, doubles and integers modulo a prime.
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

#define DEGREE 63
#define PRIME 1000000007

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// C has no generics, so a macro writes the functions for each type, given
// its zero, its addition, its multiplication and how it is made from a draw.
// `evaluate` sums the polynomial of degree 63 at `count` points, its
// coefficients and then the points drawn from a fresh generator.
#define POLYNOMIAL(T, name, zero, add, mul, convert)                                      \
    static T horner_##name(const T *coefficients, T x) {                                  \
        T p = zero;                                                                       \
        for (int j = DEGREE; j >= 0; j--) p = add(mul(p, x), coefficients[j]);            \
        return p;                                                                         \
    }                                                                                     \
                                                                                          \
    static T sum_##name(const T *coefficients, const T *points, size_t count) {           \
        T sum = zero;                                                                     \
        for (size_t i = 0; i < count; i++)                                                \
            sum = add(sum, horner_##name(coefficients, points[i]));                       \
        return sum;                                                                       \
    }                                                                                     \
                                                                                          \
    static T evaluate_##name(size_t count) {                                              \
        uint64_t state = 0;                                                               \
        T coefficients[DEGREE + 1];                                                       \
        for (int j = 0; j <= DEGREE; j++) coefficients[j] = convert(next_random(&state)); \
        T *points = malloc(count * sizeof *points);                                       \
        for (size_t i = 0; i < count; i++) points[i] = convert(next_random(&state));      \
        T sum = sum_##name(coefficients, points, count);                                  \
        free(points);                                                                     \
        return sum;                                                                       \
    }

#define ADD(a, b) ((a) + (b))
#define MUL(a, b) ((a) * (b))
#define ADD_MOD(a, b) (((a) + (b)) % PRIME)
#define MUL_MOD(a, b) ((a) * (b) % PRIME)
#define INTEGER(draw) (draw)
#define DOUBLE(draw) ((double)((draw) >> 11) * 0x1p-53 * 2 - 1)
#define MODULAR(draw) ((draw) % PRIME)

POLYNOMIAL(uint64_t, integer, 0, ADD, MUL, INTEGER)
POLYNOMIAL(double, double, 0.0, ADD, MUL, DOUBLE)
POLYNOMIAL(uint64_t, modular, 0, ADD_MOD, MUL_MOD, MODULAR)

int main(int argc, char **argv) {
    size_t count = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    printf("integers %" PRIu64 "\n", evaluate_integer(count));
    printf("doubles %.9f\n", evaluate_double(count));
    printf("modular %" PRIu64 "\n", evaluate_modular(count));
}
