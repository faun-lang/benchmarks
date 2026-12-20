// Histogram: equalise the brightness of colour frames through a histogram of it.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum { SIZE = 512, PIXELS = SIZE * SIZE };

struct pixel {
    uint8_t red, green, blue;
};

static uint64_t state = 42;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static double luma(struct pixel p) { return 0.299 * p.red + 0.587 * p.green + 0.114 * p.blue; }

// The value clamped to 0 to 255 and truncated.
static int to_byte(double value) { return value < 0 ? 0 : value > 255 ? 255 : (int)value; }

int main(int argc, char **argv) {
    int frames = argc > 1 ? atoi(argv[1]) : 10;
    struct pixel *image = malloc(PIXELS * sizeof(struct pixel));
    long red = 0, green = 0, blue = 0;
    for (int frame = 0; frame < frames; frame++) {
        for (int y = 0; y < SIZE; y++) {
            for (int x = 0; x < SIZE; x++) {
                uint64_t noise = next();
                image[y * SIZE + x] = (struct pixel){
                    x * 192 / SIZE + (noise & 63),
                    y * 192 / SIZE + (noise >> 8 & 63),
                    (x + y) * 96 / SIZE + (noise >> 16 & 63),
                };
            }
        }

        long cdf[256] = {0};
        for (int i = 0; i < PIXELS; i++) cdf[to_byte(luma(image[i]))]++;
        for (int level = 1; level < 256; level++) cdf[level] += cdf[level - 1];

        for (int i = 0; i < PIXELS; i++) {
            struct pixel p = image[i];
            double y = luma(p);
            double cr = (p.red - y) * 0.713 + 128;
            double cb = (p.blue - y) * 0.564 + 128;
            double equalised = cdf[to_byte(y)] * (255.0 / PIXELS);
            red += to_byte(equalised + (cr - 128) * 1.4);
            green += to_byte(equalised - 0.343 * (cb - 128) - 0.711 * (cr - 128));
            blue += to_byte(equalised + 1.765 * (cb - 128));
        }
    }
    printf("%ld %ld %ld\n", red, green, blue);
    free(image);
}
