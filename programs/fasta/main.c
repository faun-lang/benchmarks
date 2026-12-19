// Fasta: write a repeated DNA sequence and two random ones, sixty bases to a line.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char alu[] =
    "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGG"
    "TCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCG"
    "GGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG"
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTC"
    "TCAAAAA";

static const char iub[] = "acgtBDHKMNRSVWY";
static const double iub_probabilities[] = {
    0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02,
};

static const char homo_sapiens[] = "acgt";
static const double homo_sapiens_probabilities[] = {
    0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008,
};

static unsigned seed = 42;

static double random_fraction(void) {
    seed = (seed * 3877 + 29573) % 139968;
    return seed / 139968.0;
}

static char pick(const char *bases, const double *probabilities, double fraction) {
    int i = 0;
    for (; bases[i + 1]; i++) {
        fraction -= probabilities[i];
        if (fraction < 0) break;
    }
    return bases[i];
}

static void repeat(const char *sequence, int n) {
    int length = strlen(sequence);
    for (int i = 0; i < n; i++) {
        putchar(sequence[i % length]);
        if (i % 60 == 59) putchar('\n');
    }
    if (n % 60 != 0) putchar('\n');
}

static void random_bases(const char *bases, const double *probabilities, int n) {
    for (int i = 0; i < n; i++) {
        putchar(pick(bases, probabilities, random_fraction()));
        if (i % 60 == 59) putchar('\n');
    }
    if (n % 60 != 0) putchar('\n');
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 1000;
    puts(">ONE Homo sapiens alu");
    repeat(alu, 2 * n);
    puts(">TWO IUB ambiguity codes");
    random_bases(iub, iub_probabilities, 3 * n);
    puts(">THREE Homo sapiens frequency");
    random_bases(homo_sapiens, homo_sapiens_probabilities, 5 * n);
}
