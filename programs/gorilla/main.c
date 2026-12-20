// Gorilla: compress generated time series by delta-of-delta and XOR into bits, decompress it, and check the round trip.
#include <stdbit.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static uint64_t bits_of(double x) {
    uint64_t bits;
    memcpy(&bits, &x, sizeof bits);
    return bits;
}

static double double_of(uint64_t bits) {
    double x;
    memcpy(&x, &bits, sizeof x);
    return x;
}

// Bits written into 64-bit words, most significant first.
typedef struct {
    uint64_t *words;
    size_t length;
} Bits;

static void put(Bits *bits, uint64_t value, int width) {
    int free = 64 - (int)(bits->length % 64);
    if (free == 64) bits->words[bits->length / 64] = 0;
    uint64_t *last = &bits->words[bits->length / 64];
    if (width <= free) {
        *last |= value << (free - width);
    } else {
        *last |= value >> (width - free);
        last[1] = value << (64 - (width - free));
    }
    bits->length += width;
}

static uint64_t get(const uint64_t *words, size_t *position, int width) {
    int offset = (int)(*position % 64), free = 64 - offset;
    const uint64_t *word = &words[*position / 64];
    *position += width;
    if (width <= free) return word[0] << offset >> (64 - width);
    int rest = width - free;
    return word[0] << offset >> offset << rest | word[1] >> (64 - rest);
}

// A delta of delta between -63 and 64 takes 7 bits, up to 256 9 bits, up to 2048 12 bits, and any other 32.
static void put_delta(Bits *bits, int64_t d) {
    if (d == 0) {
        put(bits, 0, 1);
    } else if (d >= -63 && d <= 64) {
        put(bits, 2, 2);
        put(bits, (uint64_t)d & 0x7f, 7);
    } else if (d >= -255 && d <= 256) {
        put(bits, 6, 3);
        put(bits, (uint64_t)d & 0x1ff, 9);
    } else if (d >= -2047 && d <= 2048) {
        put(bits, 14, 4);
        put(bits, (uint64_t)d & 0xfff, 12);
    } else {
        put(bits, 15, 4);
        put(bits, (uint64_t)d & 0xffffffff, 32);
    }
}

static int64_t get_signed(const uint64_t *words, size_t *position, int width) {
    int64_t field = (int64_t)get(words, position, width);
    return field > (int64_t)1 << (width - 1) ? field - ((int64_t)1 << width) : field;
}

static int64_t get_delta(const uint64_t *words, size_t *position) {
    if (!get(words, position, 1)) return 0;
    if (!get(words, position, 1)) return get_signed(words, position, 7);
    if (!get(words, position, 1)) return get_signed(words, position, 9);
    if (!get(words, position, 1)) return get_signed(words, position, 12);
    return get_signed(words, position, 32);
}

// The window of meaningful bits the last value wrote, as its leading and trailing zeros.
typedef struct {
    int leading, trailing;
} Window;

static void put_xor(Bits *bits, uint64_t x, Window *window) {
    if (x == 0) {
        put(bits, 0, 1);
        return;
    }
    int leading = (int)stdc_leading_zeros_ull(x), trailing = (int)stdc_trailing_zeros_ull(x);
    if (leading > 31) leading = 31;
    if (leading >= window->leading && trailing >= window->trailing) {
        put(bits, 2, 2);
    } else {
        put(bits, 3, 2);
        put(bits, (uint64_t)leading, 5);
        put(bits, (uint64_t)(64 - leading - trailing) % 64, 6);
        *window = (Window){leading, trailing};
    }
    put(bits, x >> window->trailing, 64 - window->leading - window->trailing);
}

static uint64_t get_xor(const uint64_t *words, size_t *position, Window *window) {
    if (!get(words, position, 1)) return 0;
    if (get(words, position, 1)) {
        int leading = (int)get(words, position, 5), length = (int)get(words, position, 6);
        if (length == 0) length = 64;
        *window = (Window){leading, 64 - leading - length};
    }
    return get(words, position, 64 - window->leading - window->trailing) << window->trailing;
}

static Bits compress(const int64_t *times, const double *values, size_t n) {
    Bits bits = {malloc((2 * n + 4) * sizeof(uint64_t)), 0};
    put(&bits, (uint64_t)times[0], 64);
    put(&bits, bits_of(values[0]), 64);
    int64_t delta = 0;
    Window window = {64, 64};
    for (size_t i = 1; i < n; i++) {
        int64_t next = times[i] - times[i - 1];
        put_delta(&bits, next - delta);
        delta = next;
        put_xor(&bits, bits_of(values[i]) ^ bits_of(values[i - 1]), &window);
    }
    return bits;
}

static void decompress(const uint64_t *words, size_t n, int64_t *times, double *values) {
    size_t position = 0;
    times[0] = (int64_t)get(words, &position, 64);
    uint64_t value = get(words, &position, 64);
    values[0] = double_of(value);
    int64_t delta = 0;
    Window window = {0, 0};
    for (size_t i = 1; i < n; i++) {
        delta += get_delta(words, &position);
        times[i] = times[i - 1] + delta;
        value ^= get_xor(words, &position, &window);
        values[i] = double_of(value);
    }
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? (size_t)atol(argv[1]) : 1;
    int64_t *times = malloc(n * sizeof *times);
    double *values = malloc(n * sizeof *values);
    uint64_t state = 0;
    int64_t time = 1700000000, eighths = 80000;
    for (size_t i = 0; i < n; i++) {
        uint64_t r = next_random(&state);
        if (r % 16 < 12) {
            time += 60;
        } else if (r % 16 < 15) {
            time += 40 + (int64_t)(r / 16 % 41);
        } else {
            time += 60 + (int64_t)(r / 16 % 4000);
        }
        uint64_t s = next_random(&state);
        if (s % 4 != 0) eighths += (int64_t)(s / 4 % 33) - 16;
        times[i] = time;
        values[i] = (double)eighths / 8.0;
    }

    Bits bits = compress(times, values, n);
    int64_t *restored_times = malloc(n * sizeof *restored_times);
    double *restored_values = malloc(n * sizeof *restored_values);
    decompress(bits.words, n, restored_times, restored_values);
    uint64_t checksum = 0;
    for (size_t i = 0; i < n; i++) {
        if (restored_times[i] != times[i] || restored_values[i] != values[i]) {
            fputs("the round trip changed the samples\n", stderr);
            return 1;
        }
        checksum += (uint64_t)restored_times[i] ^ bits_of(restored_values[i]);
    }
    printf("%zu\n%llu\n", bits.length, (unsigned long long)checksum);
    free(times);
    free(values);
    free(bits.words);
    free(restored_times);
    free(restored_values);
}
