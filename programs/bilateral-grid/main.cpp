// Bilateral grid: smooth an image but not its edges, through a coarse grid of its pixels by place and intensity.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdlib>
#include <print>
#include <string>
#include <vector>

constexpr int cell = 8, levels = 16, depth = 256 / levels + 1;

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

// Each cell of `from` with its neighbours along one axis, weighted 1 4 6 4 1,
// into `to`. Neighbours along the axis are `stride` apart and it is `extent`
// long; cells past its ends count as zero.
void blur(const std::vector<double>& from, std::vector<double>& to, int stride, int extent) {
    constexpr std::array<double, 5> weights{1, 4, 6, 4, 1};
    for (int i = 0; i < static_cast<int>(to.size()); i++) {
        int at = i / stride % extent;
        double sum = 0;
        for (int k = -2; k <= 2; k++) {
            if (at + k >= 0 && at + k < extent) sum += weights[k + 2] * from[i + k * stride];
        }
        to[i] = sum;
    }
}

// Blurs `grid` along intensity, across and down into `blurred`, overwriting
// `grid` on the way.
void blur_grid(std::vector<double>& grid, std::vector<double>& blurred, int width) {
    blur(grid, blurred, 1, depth);
    blur(blurred, grid, depth, width);
    blur(grid, blurred, depth * width, width);
}

double lerp(double a, double b, double t) { return a + (b - a) * t; }

// The grid at pixel (x, y) of intensity k, between the eight cells around it.
double sample(const std::vector<double>& grid, int width, int x, int y, int k) {
    int i = ((y / cell) * width + x / cell) * depth + k / levels;
    int across = depth, down = width * depth;
    double tx = static_cast<double>(x % cell) / cell;
    double ty = static_cast<double>(y % cell) / cell;
    double tz = static_cast<double>(k % levels) / levels;
    auto plane = [&](int i) {
        return lerp(lerp(grid[i], grid[i + across], tx), lerp(grid[i + down], grid[i + down + across], tx), ty);
    };
    return lerp(plane(i), plane(i + 1), tz);
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 1024;
    SplitMix64 random(42);
    std::vector<std::uint8_t> image;
    image.reserve(n * n);
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int square = (x / 32 + y / 32) % 2 * 128;
            int value = (x + y) * 96 / n + square + static_cast<int>(random.next() >> 59) - 16;
            image.push_back(std::clamp(value, 0, 255));
        }
    }

    int width = n / cell + 2;
    std::vector<double> sums(width * width * depth), counts(sums.size());
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int k = image[y * n + x];
            int i = ((y + cell / 2) / cell * width + (x + cell / 2) / cell) * depth + (k + levels / 2) / levels;
            sums[i] += k;
            counts[i] += 1;
        }
    }
    std::vector<double> blurred_sums(sums.size()), blurred_counts(counts.size());
    blur_grid(sums, blurred_sums, width);
    blur_grid(counts, blurred_counts, width);

    std::int64_t total = 0, change = 0;
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int k = image[y * n + x];
            double smoothed = sample(blurred_sums, width, x, y, k) / sample(blurred_counts, width, x, y, k);
            int rounded = static_cast<int>(smoothed + 0.5);
            total += rounded;
            change += std::abs(rounded - k);
        }
    }
    std::println("{} {}", total, change);
}
