// Factor: factor random numbers into primes by Pollard's rho and Miller–Rabin.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    uint64_t count, smallest, largest;
} Factors;

static uint64_t state;

static uint64_t next(void) {
    state += 0x9e3779b97f4a7c15;
    uint64_t z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static uint64_t power(uint64_t base, uint64_t exponent, uint64_t m) {
    uint64_t result = 1;
    base %= m;
    for (; exponent; exponent >>= 1) {
        if (exponent & 1) result = result * base % m;
        base = base * base % m;
    }
    return result;
}

static uint64_t gcd(uint64_t a, uint64_t b) {
    while (b) {
        uint64_t r = a % b;
        a = b;
        b = r;
    }
    return a;
}

// Miller–Rabin with the bases 2, 7 and 61, exact below 2^32.
static bool is_prime(uint64_t m) {
    uint64_t d = m - 1, s = 0;
    for (; d % 2 == 0; d /= 2) s++;
    static const uint64_t bases[] = {2, 7, 61};
    for (int i = 0; i < 3; i++) {
        if (bases[i] >= m) continue;
        uint64_t x = power(bases[i], d, m);
        if (x == 1 || x == m - 1) continue;
        bool composite = true;
        for (uint64_t r = 1; r < s && composite; r++) {
            x = x * x % m;
            if (x == m - 1) composite = false;
        }
        if (composite) return false;
    }
    return true;
}

// A divisor of the composite m other than 1 and m, by Pollard's rho with Floyd's cycle-finding.
static uint64_t rho(uint64_t m) {
    for (uint64_t c = 1;; c++) {
        uint64_t x = 2, y = 2, d = 1;
        while (d == 1) {
            x = (x * x + c) % m;
            y = (y * y + c) % m;
            y = (y * y + c) % m;
            d = gcd(x > y ? x - y : y - x, m);
        }
        if (d != m) return d;
    }
}

static void add(Factors *f, uint64_t prime) {
    f->count++;
    if (f->smallest == 0 || prime < f->smallest) f->smallest = prime;
    if (prime > f->largest) f->largest = prime;
}

static void factor(uint64_t m, Factors *f) {
    if (m == 1) return;
    if (is_prime(m)) {
        add(f, m);
        return;
    }
    uint64_t d = rho(m);
    factor(d, f);
    factor(m / d, f);
}

int main(int argc, char **argv) {
    uint64_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000;
    uint64_t count = 0, largest = 0, smallest = 0;
    for (uint64_t i = 0; i < n; i++) {
        uint64_t m = next() >> 32 | 1;
        Factors f = {0};
        // Rho does poorly on the smallest primes, so they are divided out first.
        static const uint64_t small[] = {3, 5, 7};
        for (int j = 0; j < 3; j++) {
            for (; m % small[j] == 0; m /= small[j]) add(&f, small[j]);
        }
        factor(m, &f);
        count += f.count;
        largest += f.largest;
        smallest += f.smallest;
    }
    printf("factors %llu\nlargest %llu\nsmallest %llu\n", (unsigned long long)count, (unsigned long long)largest,
           (unsigned long long)smallest);
}
