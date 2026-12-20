// Conjugate gradient: solve a sparse symmetric system stored in compressed rows.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum { ROUNDS = 20 };

static uint64_t state = 0;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static double fraction(void) {
    return (next() >> 11) * 0x1p-53;
}

typedef struct {
    size_t from, to;
    double weight;
} Edge;

// Each row's entries are columns[starts[i]] to columns[starts[i + 1]], its diagonal first.
typedef struct {
    size_t n, *starts, *columns;
    double *values;
} Matrix;

static Matrix random_matrix(size_t n) {
    Edge *edges = malloc(4 * n * sizeof *edges);
    size_t count = 0;
    for (size_t k = 0; k < 4 * n; k++) {
        size_t i = next() % n, j = next() % n;
        double w = fraction();
        if (i != j) edges[count++] = (Edge){i, j, w};
    }

    Matrix a = {n, calloc(n + 1, sizeof(size_t))};
    for (size_t i = 0; i < n; i++) a.starts[i + 1] = 1;
    for (size_t k = 0; k < count; k++) {
        a.starts[edges[k].from + 1]++;
        a.starts[edges[k].to + 1]++;
    }
    for (size_t i = 0; i < n; i++) a.starts[i + 1] += a.starts[i];
    a.columns = malloc(a.starts[n] * sizeof *a.columns);
    a.values = malloc(a.starts[n] * sizeof *a.values);

    size_t *filled = malloc(n * sizeof *filled);
    for (size_t i = 0; i < n; i++) filled[i] = a.starts[i] + 1;
    for (size_t k = 0; k < count; k++) {
        Edge e = edges[k];
        a.columns[filled[e.from]] = e.to;
        a.values[filled[e.from]++] = -e.weight;
        a.columns[filled[e.to]] = e.from;
        a.values[filled[e.to]++] = -e.weight;
    }
    for (size_t i = 0; i < n; i++) {
        double sum = 0;
        for (size_t k = a.starts[i] + 1; k < a.starts[i + 1]; k++) sum -= a.values[k];
        a.columns[a.starts[i]] = i;
        a.values[a.starts[i]] = 1 + sum;
    }
    free(filled);
    free(edges);
    return a;
}

static void multiply(Matrix a, const double *p, double *q) {
    for (size_t i = 0; i < a.n; i++) {
        double sum = 0;
        for (size_t k = a.starts[i]; k < a.starts[i + 1]; k++) sum += a.values[k] * p[a.columns[k]];
        q[i] = sum;
    }
}

static double dot(const double *u, const double *v, size_t n) {
    double sum = 0;
    for (size_t i = 0; i < n; i++) sum += u[i] * v[i];
    return sum;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoul(argv[1], NULL, 10) : 1000;
    Matrix a = random_matrix(n);
    double *x = calloc(n, sizeof *x), *r = malloc(n * sizeof *r);
    double *p = malloc(n * sizeof *p), *q = malloc(n * sizeof *q);
    for (size_t i = 0; i < n; i++) r[i] = p[i] = fraction();

    double rr = dot(r, r, n);
    for (int round = 0; round < ROUNDS; round++) {
        multiply(a, p, q);
        double alpha = rr / dot(p, q, n);
        for (size_t i = 0; i < n; i++) {
            x[i] += alpha * p[i];
            r[i] -= alpha * q[i];
        }
        double next_rr = dot(r, r, n), beta = next_rr / rr;
        for (size_t i = 0; i < n; i++) p[i] = r[i] + beta * p[i];
        rr = next_rr;
    }

    double sum = 0;
    for (size_t i = 0; i < n; i++) sum += x[i];
    printf("residual %.9f\nsum %.9f\n", sqrt(rr), sum);
    free(x);
    free(r);
    free(p);
    free(q);
    free(a.starts);
    free(a.columns);
    free(a.values);
}
