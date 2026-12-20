// NL-means: denoise an image, each pixel the mean of those around it weighted by how alike their patches are.
#include <algorithm>
#include <cstdint>
#include <print>
#include <string>
#include <vector>

// Offsets and patches both reach 3 pixels each way: a 7 by 7 window, 7 by 7 patches.
constexpr int radius = 3;

// SplitMix64.
struct Random {
    std::uint64_t state = 42;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    double uniform() { return double(next() >> 11) / 9007199254740992.0; }
};

double pixel(const std::vector<double>& image, int n, int x, int y) {
    return image[std::clamp(y, 0, n - 1) * n + std::clamp(x, 0, n - 1)];
}

// Near exp(-distance / 0.7): (1 - distance / 180) to the 256th power, by squaring eight times.
double weight(double distance) {
    double w = 1 - distance / 180;
    if (w < 0) return 0;
    for (int i = 0; i < 8; i++) w *= w;
    return w;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 512;
    Random random;
    std::vector<double> image(n * n);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++) image[y * n + x] = 0.75 * (double(x + y) / (2 * n)) + 0.25 * random.uniform();

    int p = n + 2 * radius;
    std::vector<double> differences(p * p), columns(n * p), sums(n * n), weights(n * n);
    for (int dy = -radius; dy <= radius; dy++) {
        for (int dx = -radius; dx <= radius; dx++) {
            for (int y = 0; y < p; y++)
                for (int x = 0; x < p; x++) {
                    double d = pixel(image, n, x - radius, y - radius) -
                               pixel(image, n, x - radius + dx, y - radius + dy);
                    differences[y * p + x] = d * d;
                }
            for (int y = 0; y < n; y++)
                for (int x = 0; x < p; x++) {
                    double sum = 0;
                    for (int t = 0; t <= 2 * radius; t++) sum += differences[(y + t) * p + x];
                    columns[y * p + x] = sum;
                }
            for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++) {
                    double distance = 0;
                    for (int t = 0; t <= 2 * radius; t++) distance += columns[y * p + x + t];
                    double w = weight(distance);
                    sums[y * n + x] += w * pixel(image, n, x + dx, y + dy);
                    weights[y * n + x] += w;
                }
        }
    }

    std::int64_t sum = 0;
    for (int i = 0; i < n * n; i++) sum += std::int64_t(sums[i] / weights[i] * 255 + 0.5);
    std::println("{}", sum);
}
