// Histogram: equalise the brightness of colour frames through a histogram of it.
#include <algorithm>
#include <array>
#include <cstdint>
#include <numeric>
#include <print>
#include <string>
#include <vector>

constexpr int size = 512, pixels = size * size;

struct Pixel {
    std::uint8_t red, green, blue;
};

class SplitMix64 {
    std::uint64_t state;

public:
    explicit SplitMix64(std::uint64_t seed) : state(seed) {}

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

double luma(Pixel p) { return 0.299 * p.red + 0.587 * p.green + 0.114 * p.blue; }

// The value clamped to 0 to 255 and truncated.
int to_byte(double value) { return static_cast<int>(std::clamp(value, 0.0, 255.0)); }

int main(int argc, char** argv) {
    int frames = argc > 1 ? std::stoi(argv[1]) : 10;
    SplitMix64 random(42);
    std::vector<Pixel> image(pixels);
    std::int64_t red = 0, green = 0, blue = 0;
    for (int frame = 0; frame < frames; frame++) {
        for (int y = 0; y < size; y++) {
            for (int x = 0; x < size; x++) {
                std::uint64_t noise = random.next();
                image[y * size + x] = {
                    static_cast<std::uint8_t>(x * 192 / size + (noise & 63)),
                    static_cast<std::uint8_t>(y * 192 / size + (noise >> 8 & 63)),
                    static_cast<std::uint8_t>((x + y) * 96 / size + (noise >> 16 & 63)),
                };
            }
        }

        std::array<std::int64_t, 256> cdf{};
        for (Pixel p : image) cdf[to_byte(luma(p))]++;
        std::partial_sum(cdf.begin(), cdf.end(), cdf.begin());

        for (Pixel p : image) {
            double y = luma(p);
            double cr = (p.red - y) * 0.713 + 128;
            double cb = (p.blue - y) * 0.564 + 128;
            double equalised = cdf[to_byte(y)] * (255.0 / pixels);
            red += to_byte(equalised + (cr - 128) * 1.4);
            green += to_byte(equalised - 0.343 * (cb - 128) - 0.711 * (cr - 128));
            blue += to_byte(equalised + 1.765 * (cb - 128));
        }
    }
    std::println("{} {} {}", red, green, blue);
}
