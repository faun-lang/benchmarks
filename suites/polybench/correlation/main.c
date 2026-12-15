// Correlation: the correlation matrix of a data set's columns, after
// PolyBench/C 4.2.1's datamining/correlation (OSU), the data made from the
// round's number each round.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#define ROUNDS 2

int main(int argc, char **argv) {
    // As many columns as rows.
    int m = atoi(argv[1]), n = m;
    double float_n = (double)n, eps = 0.1;
    double *data = malloc((size_t)n * m * sizeof(double));
    double *corr = malloc((size_t)m * m * sizeof(double));
    double *mean = malloc(m * sizeof(double)), *stddev = malloc(m * sizeof(double));
    // Each value, in millionths, cut to a whole number and summed.
    long long checksum = 0;
    for (int r = 0; r < ROUNDS; r++) {
        for (int i = 0; i < n; i++)
            for (int j = 0; j < m; j++) data[i * m + j] = (double)((i * j + r) % m) / m;
        for (int j = 0; j < m; j++) {
            mean[j] = 0.0;
            for (int i = 0; i < n; i++) mean[j] += data[i * m + j];
            mean[j] /= float_n;
        }
        for (int j = 0; j < m; j++) {
            stddev[j] = 0.0;
            for (int i = 0; i < n; i++)
                stddev[j] += (data[i * m + j] - mean[j]) * (data[i * m + j] - mean[j]);
            stddev[j] /= float_n;
            stddev[j] = sqrt(stddev[j]);
            stddev[j] = stddev[j] <= eps ? 1.0 : stddev[j];
        }
        for (int i = 0; i < n; i++)
            for (int j = 0; j < m; j++) {
                data[i * m + j] -= mean[j];
                data[i * m + j] /= sqrt(float_n) * stddev[j];
            }
        for (int i = 0; i < m - 1; i++) {
            corr[i * m + i] = 1.0;
            for (int j = i + 1; j < m; j++) {
                corr[i * m + j] = 0.0;
                for (int k = 0; k < n; k++) corr[i * m + j] += (data[k * m + i] * data[k * m + j]);
                corr[j * m + i] = corr[i * m + j];
            }
        }
        corr[(m - 1) * m + m - 1] = 1.0;
        for (int i = 0; i < m * m; i++) checksum += (long long)(corr[i] * 1000000.0);
    }
    printf("%d\n%lld\n", m, checksum);
    free(data), free(corr), free(mean), free(stddev);
    return 0;
}
