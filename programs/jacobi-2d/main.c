// Jacobi-2d: a five-point stencil averaged from one grid into another and
// back, for a number of time steps, after PolyBench/C 4.2.1's
// stencils/jacobi-2d (OSU), its input made from the round's number each round.
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 4
#define TSTEPS 100

int main(int argc, char **argv) {
    int n = atoi(argv[1]);
    double *A = malloc((size_t)n * n * sizeof(double));
    double *B = malloc((size_t)n * n * sizeof(double));
    // Each value, in millionths, cut to a whole number and summed.
    long long checksum = 0;
    for (int r = 0; r < ROUNDS; r++) {
        for (int i = 0; i < n; i++)
            for (int j = 0; j < n; j++) {
                A[i * n + j] = ((double)(i * (j + 2) + 2 + r)) / n;
                B[i * n + j] = ((double)(i * (j + 3) + 3 + r)) / n;
            }
        for (int t = 0; t < TSTEPS; t++) {
            for (int i = 1; i < n - 1; i++)
                for (int j = 1; j < n - 1; j++)
                    B[i * n + j] = 0.2 * (A[i * n + j] + A[i * n + j - 1] + A[i * n + 1 + j] +
                                          A[(1 + i) * n + j] + A[(i - 1) * n + j]);
            for (int i = 1; i < n - 1; i++)
                for (int j = 1; j < n - 1; j++)
                    A[i * n + j] = 0.2 * (B[i * n + j] + B[i * n + j - 1] + B[i * n + 1 + j] +
                                          B[(1 + i) * n + j] + B[(i - 1) * n + j]);
        }
        for (int i = 0; i < n * n; i++) checksum += (long long)(A[i] * 1000000.0);
    }
    printf("%d\n%lld\n", n, checksum);
    free(A), free(B);
    return 0;
}
