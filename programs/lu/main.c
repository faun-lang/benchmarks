// LU: factor a matrix into lower and upper triangles in place, without
// pivoting, after PolyBench/C 4.2.1's linear-algebra/solvers/lu (OSU), the
// matrix made from the round's number each round.
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 2

int main(int argc, char **argv) {
    int n = atoi(argv[1]);
    double *A = malloc((size_t)n * n * sizeof(double));
    // Each value, in millionths, cut to a whole number and summed.
    long long checksum = 0;
    for (int r = 0; r < ROUNDS; r++) {
        // Diagonally dominant, so that it factors without pivoting.
        for (int i = 0; i < n; i++)
            for (int j = 0; j < n; j++)
                A[i * n + j] = i == j ? (double)n : (double)((i + j + r) % n) / n;
        for (int i = 0; i < n; i++) {
            for (int j = 0; j < i; j++) {
                for (int k = 0; k < j; k++) A[i * n + j] -= A[i * n + k] * A[k * n + j];
                A[i * n + j] /= A[j * n + j];
            }
            for (int j = i; j < n; j++)
                for (int k = 0; k < i; k++) A[i * n + j] -= A[i * n + k] * A[k * n + j];
        }
        for (int i = 0; i < n * n; i++) checksum += (long long)(A[i] * 1000000.0);
    }
    printf("%d\n%lld\n", n, checksum);
    free(A);
    return 0;
}
