// Pidigits: the first N digits of pi by the unbounded spigot, ten to a line.
// C has no big integers, so a signed one is written here, in 32-bit limbs.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    uint32_t *limbs;  // least significant first
    size_t len, cap;
    int negative;
} Big;

static void reserve(Big *a, size_t cap) {
    if (cap > a->cap) {
        a->cap = cap * 2;
        a->limbs = realloc(a->limbs, a->cap * sizeof *a->limbs);
    }
}

static Big from(uint32_t value) {
    Big a = {0};
    reserve(&a, 1);
    a.limbs[0] = value;
    a.len = value != 0;
    return a;
}

static void trim(Big *a) {
    while (a->len > 0 && a->limbs[a->len - 1] == 0) a->len--;
    if (a->len == 0) a->negative = 0;
}

// The magnitudes compared: -1, 0 or 1.
static int compare_magnitude(const Big *a, const Big *b) {
    if (a->len != b->len) return a->len < b->len ? -1 : 1;
    for (size_t i = a->len; i-- > 0;)
        if (a->limbs[i] != b->limbs[i]) return a->limbs[i] < b->limbs[i] ? -1 : 1;
    return 0;
}

static int compare(const Big *a, const Big *b) {
    if (a->negative != b->negative) return a->negative ? -1 : 1;
    int c = compare_magnitude(a, b);
    return a->negative ? -c : c;
}

static void multiply(Big *a, uint32_t m) {
    uint64_t carry = 0;
    for (size_t i = 0; i < a->len; i++) {
        uint64_t t = (uint64_t)a->limbs[i] * m + carry;
        a->limbs[i] = (uint32_t)t;
        carry = t >> 32;
    }
    if (carry) {
        reserve(a, a->len + 1);
        a->limbs[a->len++] = (uint32_t)carry;
    }
    trim(a);
}

// a += b * m, or a -= b * m where `subtract` is set; b is not negative.
static void add_multiple(Big *a, const Big *b, uint32_t m, int subtract) {
    static Big product;
    reserve(&product, b->len + 1);
    memcpy(product.limbs, b->limbs, b->len * sizeof *b->limbs);
    product.len = b->len;
    product.negative = 0;
    multiply(&product, m);
    int negative = subtract;
    if (a->len == 0) {
        reserve(a, product.len);
        memcpy(a->limbs, product.limbs, product.len * sizeof *a->limbs);
        a->len = product.len;
        a->negative = negative;
        trim(a);
        return;
    }
    if (a->negative == negative) {
        // Same signs: the magnitudes add.
        size_t len = a->len > product.len ? a->len : product.len;
        reserve(a, len + 1);
        uint64_t carry = 0;
        for (size_t i = 0; i < len; i++) {
            uint64_t t = carry;
            t += i < a->len ? a->limbs[i] : 0;
            t += i < product.len ? product.limbs[i] : 0;
            a->limbs[i] = (uint32_t)t;
            carry = t >> 32;
        }
        a->len = len;
        if (carry) a->limbs[a->len++] = (uint32_t)carry;
        return;
    }
    // Opposite signs: the smaller magnitude comes off the larger.
    const Big *big = a, *small = &product;
    int sign = a->negative;
    if (compare_magnitude(a, &product) < 0) {
        big = &product;
        small = a;
        sign = negative;
    }
    reserve(a, big->len);
    int64_t borrow = 0;
    for (size_t i = 0; i < big->len; i++) {
        int64_t t = (int64_t)big->limbs[i] - borrow - (i < small->len ? small->limbs[i] : 0);
        borrow = t < 0;
        a->limbs[i] = (uint32_t)(t + (borrow << 32));
    }
    a->len = big->len;
    a->negative = sign;
    trim(a);
}

static Big num, acc, den, scratch;

// The digit the fraction holds, where `nth` is 3 and 4 alike: never above 9,
// so found by taking the denominator off until less than it is left.
static uint32_t extract_digit(uint32_t nth) {
    scratch.len = 0;
    scratch.negative = 0;
    add_multiple(&scratch, &acc, 1, acc.negative);
    add_multiple(&scratch, &num, nth, 0);
    uint32_t digit = 0;
    while (compare(&scratch, &den) >= 0) {
        add_multiple(&scratch, &den, 1, 1);
        digit++;
    }
    return digit;
}

static void next_term(uint32_t k) {
    uint32_t k2 = k * 2 + 1;
    add_multiple(&acc, &num, 2, 0);
    multiply(&acc, k2);
    multiply(&den, k2);
    multiply(&num, k);
}

static void eliminate_digit(uint32_t d) {
    add_multiple(&acc, &den, d, 1);
    multiply(&acc, 10);
    multiply(&num, 10);
}

int main(int argc, char **argv) {
    char *end;
    long n = argc > 1 ? strtol(argv[1], &end, 10) : -1;
    if (argc < 2 || *end || n < 0) {
        fprintf(stderr, "usage: pidigits N\n");
        return 2;
    }
    num = from(1);
    acc = from(0);
    den = from(1);
    char line[11] = {0};
    long i = 0;
    for (uint32_t k = 1; i < n; k++) {
        next_term(k);
        if (compare(&num, &acc) > 0) continue;
        uint32_t d = extract_digit(3);
        if (d != extract_digit(4)) continue;
        line[i % 10] = '0' + d;
        if (++i % 10 == 0) printf("%s\t:%ld\n", line, i);
        eliminate_digit(d);
    }
    if (i % 10) printf("%-10.*s\t:%ld\n", (int)(i % 10), line, i);
    return 0;
}
