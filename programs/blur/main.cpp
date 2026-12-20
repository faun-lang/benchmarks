// Blur: soften a square image of bytes 64 times, each pixel with the eight around it.
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <print>
#include <span>
#include <string>
#include <vector>

void blur(std::size_t n, std::span<const std::uint8_t> from, std::span<std::uint8_t> to) {
    for (std::size_t y = 1; y < n - 1; y++) {
        for (std::size_t x = 1; x < n - 1; x++) {
            std::size_t i = y * n + x;
            int sum = from[i - n - 1] + 2 * from[i - n] + from[i - n + 1] +
                      2 * from[i - 1] + 4 * from[i] + 2 * from[i + 1] +
                      from[i + n - 1] + 2 * from[i + n] + from[i + n + 1];
            to[i] = sum / 16;
        }
    }
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1024;
    std::vector<std::uint8_t> a(n * n), b(n * n);
    std::uint64_t random = 12345;
    for (auto& pixel : a) {
        random ^= random << 13;
        random ^= random >> 7;
        random ^= random << 17;
        pixel = random % 256;
    }
    for (int pass = 0; pass < 32; pass++) {
        blur(n, a, b);
        blur(n, b, a);
    }
    std::println("{}", std::accumulate(a.begin(), a.end(), std::uint64_t{0}));
}
