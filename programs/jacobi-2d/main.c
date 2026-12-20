// Jacobi-2d: average each point of a grid with its four neighbours, into a second grid and back.
#include <stdio.h>
#include <stdlib.h>

static void step(int n, const double *from, double *to) {
    for (int i = 1; i < n - 1; i++)
        for (int j = 1; j < n - 1; j++)
            to[i * n + j] = 0.2 * (from[i * n + j] + from[i * n + j - 1] + from[i * n + j + 1] +
                                   from[(i + 1) * n + j] + from[(i - 1) * n + j]);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1000;
    double *a = malloc(sizeof(double) * n * n);
    double *b = malloc(sizeof(double) * n * n);
    for (int i = 0; i < n; i++)
        for (int j = 0; j < n; j++) {
            a[i * n + j] = (double)(i * (j + 2) + 2) / n;
            b[i * n + j] = (double)(i * (j + 3) + 3) / n;
        }
    for (int t = 0; t < 100; t++) {
        step(n, a, b);
        step(n, b, a);
    }
    double sum = 0;
    for (int i = 0; i < n * n; i++) sum += a[i];
    printf("%.6f\n", sum / n / n);
    free(a);
    free(b);
}
