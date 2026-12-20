// Spectral norm: estimate the largest singular value of an infinite matrix by the power method.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

static double entry(int i, int j) {
    return 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1);
}

static void times(const double *u, double *out, int n) {
    for (int i = 0; i < n; i++) {
        out[i] = 0;
        for (int j = 0; j < n; j++) out[i] += entry(i, j) * u[j];
    }
}

static void times_transposed(const double *u, double *out, int n) {
    for (int i = 0; i < n; i++) {
        out[i] = 0;
        for (int j = 0; j < n; j++) out[i] += entry(j, i) * u[j];
    }
}

static void times_both(const double *u, double *out, int n) {
    double v[n];
    times(u, v, n);
    times_transposed(v, out, n);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 100;
    double u[n], v[n];
    for (int i = 0; i < n; i++) u[i] = 1;
    for (int i = 0; i < 10; i++) {
        times_both(u, v, n);
        times_both(v, u, n);
    }
    double uv = 0, vv = 0;
    for (int i = 0; i < n; i++) {
        uv += u[i] * v[i];
        vv += v[i] * v[i];
    }
    printf("%.9f\n", sqrt(uv / vv));
}
