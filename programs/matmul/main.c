// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop.
#include <stdio.h>
#include <stdlib.h>

static double *generate(int n) {
    double *a = malloc(sizeof(double) * n * n);
    double scale = 1.0 / n / n;
    for (int i = 0; i < n; i++)
        for (int j = 0; j < n; j++)
            a[i * n + j] = scale * (i - j) * (i + j);
    return a;
}

static double *multiply(int n, const double *a, const double *b) {
    double *c = calloc((size_t)n * n, sizeof(double));
    for (int i = 0; i < n; i++)
        for (int k = 0; k < n; k++)
            for (int j = 0; j < n; j++)
                c[i * n + j] += a[i * n + k] * b[k * n + j];
    return c;
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1000;
    double *a = generate(n), *b = generate(n);
    double *c = multiply(n, a, b);
    printf("%.6f\n", c[n / 2 * n + n / 2]);
    free(a);
    free(b);
    free(c);
}
