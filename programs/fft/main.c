// FFT: transform 262,144 complex numbers by a radix-2 fast Fourier transform, again and again.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#define N 262144

typedef struct {
    double re, im;
} Complex;

static Complex mul(Complex a, Complex b) {
    return (Complex){a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re};
}

static void fft(Complex *x, int n) {
    for (int i = 1, j = 0; i < n; i++) {
        int bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) {
            Complex t = x[i];
            x[i] = x[j];
            x[j] = t;
        }
    }
    for (int len = 2; len <= n; len <<= 1) {
        double angle = -2 * M_PI / len;
        Complex turn = {cos(angle), sin(angle)};
        for (int start = 0; start < n; start += len) {
            Complex w = {1, 0};
            for (int k = start; k < start + len / 2; k++) {
                Complex u = x[k], v = mul(x[k + len / 2], w);
                x[k] = (Complex){u.re + v.re, u.im + v.im};
                x[k + len / 2] = (Complex){u.re - v.re, u.im - v.im};
                w = mul(w, turn);
            }
        }
    }
}

int main(int argc, char **argv) {
    int passes = argc > 1 ? atoi(argv[1]) : 12;
    Complex *x = malloc(N * sizeof *x);
    Complex sum = {0, 0};
    for (int pass = 0; pass < passes; pass++) {
        for (int i = 0; i < N; i++) {
            x[i].re = (((i * 73 + pass * 31 + 19) & 1023) - 512) / 512.0;
            x[i].im = (((i * 19 + pass * 97 + 7) & 1023) - 512) / 1024.0;
        }
        fft(x, N);
        for (int i = 0; i < N; i += 17) {
            sum.re += x[i].re;
            sum.im += x[i].im;
        }
    }
    printf("%.6f %.6f\n", sum.re, sum.im);
    free(x);
}
