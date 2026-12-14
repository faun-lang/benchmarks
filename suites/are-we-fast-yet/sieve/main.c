// Sieve: count the primes up to 5000 with the sieve of Eratosthenes, as many times as asked.
// A C translation of Are We Fast Yet's benchmarks/C++/src/sieve.h (MIT), changed to take its number of iterations as an argument.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define NUM_FLAGS 5000

static int32_t sieve(bool *flags, int32_t size) {
    int32_t prime_count = 0;
    for (int32_t i = 2; i <= size; i += 1) {
        if (flags[i - 1]) {
            prime_count += 1;
            int32_t k = i + i;
            while (k <= size) {
                flags[k - 1] = false;
                k += i;
            }
        }
    }
    return prime_count;
}

static int32_t benchmark(void) {
    bool flags[NUM_FLAGS];
    for (int32_t i = 0; i < NUM_FLAGS; i += 1) flags[i] = true;
    return sieve(flags, NUM_FLAGS);
}

static bool verify_result(int32_t result) { return result == 669; }

int main(int argc, char **argv) {
    char *end;
    int64_t iterations = argc > 1 ? strtoll(argv[1], &end, 10) : 0;
    if (iterations <= 0 || *end != '\0') {
        fprintf(stderr, "usage: sieve ITERATIONS\n");
        return 2;
    }
    int64_t total = 0;
    for (int64_t i = 0; i < iterations; i += 1) {
        int32_t result = benchmark();
        if (!verify_result(result)) {
            printf("Benchmark failed with incorrect result\n");
            return 1;
        }
        total += result;
    }
    printf("ok\n%lld\n", (long long)total);
    return 0;
}
