// LZ77: compress generated log text, finding matches through a hash table, decompress it, and check the round trip.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char phrase[] = "GET /api/v2/frame?engine=bitters&pass=deferred&page=";

static uint64_t next_random(uint64_t *state) {
    uint64_t z = *state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Lines of the phrase and a digit, and now and then eight bytes of noise.
static uint8_t *generate(size_t length) {
    uint8_t *text = malloc(length + 64);
    uint64_t state = 0;
    for (size_t at = 0; at < length;) {
        uint64_t r = next_random(&state);
        if (r % 4 != 0) {
            memcpy(text + at, phrase, strlen(phrase));
            at += strlen(phrase);
            text[at++] = '0' + r / 4 % 10;
            text[at++] = '\n';
        } else {
            for (int i = 0; i < 8; i++) text[at++] = (uint8_t)(r >> 8 * i);
        }
    }
    return text;
}

static size_t hash(const uint8_t *bytes) {
    uint32_t word = bytes[0] | bytes[1] << 8 | bytes[2] << 16 | (uint32_t)bytes[3] << 24;
    return word * 2654435761u >> 16;
}

// Runs of up to 128 literal bytes, each after its length less one.
static size_t put_literals(uint8_t *out, size_t written, const uint8_t *bytes, size_t count) {
    while (count > 0) {
        size_t run = count < 128 ? count : 128;
        out[written++] = (uint8_t)(run - 1);
        memcpy(out + written, bytes, run);
        written += run;
        bytes += run;
        count -= run;
    }
    return written;
}

// A match is 128 plus its length less 4, then its distance back, low byte first.
static size_t compress(const uint8_t *text, size_t length, uint8_t *out) {
    uint32_t *last = calloc(65536, sizeof *last);
    size_t written = 0, start = 0, at = 0;
    while (at + 4 <= length) {
        size_t h = hash(text + at);
        size_t candidate = last[h];
        last[h] = (uint32_t)at;
        size_t distance = at - candidate, match = 0;
        if (distance > 0 && distance < 65536) {
            while (match < 131 && at + match < length && text[candidate + match] == text[at + match]) match++;
        }
        if (match < 4) {
            at++;
            continue;
        }
        written = put_literals(out, written, text + start, at - start);
        out[written++] = (uint8_t)(128 + match - 4);
        out[written++] = (uint8_t)distance;
        out[written++] = (uint8_t)(distance >> 8);
        at += match;
        start = at;
    }
    free(last);
    return put_literals(out, written, text + start, length - start);
}

static size_t decompress(const uint8_t *in, size_t length, uint8_t *out) {
    size_t written = 0;
    for (size_t at = 0; at < length;) {
        uint8_t tag = in[at++];
        if (tag < 128) {
            memcpy(out + written, in + at, tag + 1);
            at += tag + 1;
            written += tag + 1;
        } else {
            size_t distance = in[at] | in[at + 1] << 8;
            at += 2;
            // Byte by byte, since a match may overlap what it copies.
            for (int i = 0; i < tag - 128 + 4; i++, written++) out[written] = out[written - distance];
        }
    }
    return written;
}

int main(int argc, char **argv) {
    size_t length = (argc > 1 ? atol(argv[1]) : 1) << 20;
    uint8_t *text = generate(length);
    uint8_t *compressed = malloc(length + length / 128 + 1);
    size_t size = compress(text, length, compressed);
    uint8_t *restored = malloc(length);
    if (decompress(compressed, size, restored) != length || memcmp(text, restored, length) != 0) {
        fputs("the round trip changed the text\n", stderr);
        return 1;
    }
    printf("%zu\n", size);
    free(text);
    free(compressed);
    free(restored);
}
