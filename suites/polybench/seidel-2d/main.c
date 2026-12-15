// Seidel-2d: a nine-point stencil averaged in place, each point from its
// neighbours already updated above and to the left, for a number of time
// steps, after PolyBench/C 4.2.1's stencils/seidel-2d (OSU), its input made
// from the round's number each round.
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 4
#define TSTEPS 20

int main(int argc, char **argv) {
    int n = atoi(argv[1]);
    double *A = malloc((size_t)n * n * sizeof(double));
    // Each value, in millionths, cut to a whole number and summed.
    long long checksum = 0;
    for (int r = 0; r < ROUNDS; r++) {
        for (int i = 0; i < n; i++)
            for (int j = 0; j < n; j++) A[i * n + j] = ((double)(i * (j + 2) + 2 + r)) / n;
        for (int t = 0; t <= TSTEPS - 1; t++)
            for (int i = 1; i <= n - 2; i++)
                for (int j = 1; j <= n - 2; j++)
                    A[i * n + j] = (A[(i - 1) * n + j - 1] + A[(i - 1) * n + j] + A[(i - 1) * n + j + 1] +
                                    A[i * n + j - 1] + A[i * n + j] + A[i * n + j + 1] +
                                    A[(i + 1) * n + j - 1] + A[(i + 1) * n + j] + A[(i + 1) * n + j + 1]) /
                                   9.0;
        for (int i = 0; i < n * n; i++) checksum += (long long)(A[i] * 1000000.0);
    }
    printf("%d\n%lld\n", n, checksum);
    free(A);
    return 0;
}
