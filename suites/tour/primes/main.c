// Primes: count the primes below a limit with the sieve of Eratosthenes.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

static bool *sieve(size_t limit) {
    bool *prime = malloc(limit + 1);
    for (size_t n = 0; n < limit; n++) prime[n] = n >= 2;
    for (size_t n = 2; n * n < limit; n++)
        if (prime[n])
            for (size_t multiple = n * n; multiple < limit; multiple += n) prime[multiple] = false;
    return prime;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: primes LIMIT\n");
        return 2;
    }
    size_t limit = strtoull(argv[1], NULL, 10), count = 0;
    bool *prime = sieve(limit);
    for (size_t n = 0; n < limit; n++) count += prime[n];
    printf("%zu primes below %zu\n", count, limit);
    free(prime);
    return 0;
}
