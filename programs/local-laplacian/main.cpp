// Local Laplacian: bring out an image's detail with Laplacian pyramids at eight intensity levels.
#include <algorithm>
#include <array>
#include <cstdint>
#include <print>
#include <string>
#include <utility>
#include <vector>

constexpr int levels = 8, depth = 8;

using Image = std::vector<double>;

// SplitMix64.
class Random {
    std::uint64_t state;

public:
    explicit Random(std::uint64_t seed) : state(seed) {}

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    double uniform() { return static_cast<double>(next() >> 11) / 9007199254740992.0; }
};

int clamp(int i, int n) { return std::clamp(i, 0, n - 1); }

// The other coarse pixel that fine pixel `i` lies between: the next for an odd `i`, the one before for an even one.
int far(int i) { return i % 2 ? i / 2 + 1 : i / 2 - 1; }

// An image `n` across, filtered by [1 3 3 1] / 8 down its columns and then along its rows, keeping every other pixel.
Image downsample(const Image& f, int n) {
    int m = (n + 1) / 2;
    Image rows(m * n);
    for (int y = 0; y < m; y++) {
        auto row = [&](int dy) { return clamp(2 * y + dy, n) * n; };
        for (int x = 0; x < n; x++)
            rows[y * n + x] = (f[row(-1) + x] + 3 * (f[row(0) + x] + f[row(1) + x]) + f[row(2) + x]) / 8;
    }
    Image out(m * m);
    for (int y = 0; y < m; y++) {
        for (int x = 0; x < m; x++) {
            auto at = [&](int dx) { return rows[y * n + clamp(2 * x + dx, n)]; };
            out[y * m + x] = (at(-1) + 3 * (at(0) + at(1)) + at(2)) / 8;
        }
    }
    return out;
}

// An image `m` across, stretched to `n` across along its rows and then down its columns.
Image upsample(const Image& c, int m, int n) {
    Image rows(n * m);
    for (int y = 0; y < m; y++)
        for (int x = 0; x < n; x++) rows[y * n + x] = 0.75 * c[y * m + x / 2] + 0.25 * c[y * m + clamp(far(x), m)];
    Image out(n * n);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++)
            out[y * n + x] = 0.75 * rows[y / 2 * n + x] + 0.25 * rows[clamp(far(y), m) * n + x];
    return out;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 1024;
    std::array<int, depth> sizes;
    sizes[0] = n;
    for (int j = 1; j < depth; j++) sizes[j] = (sizes[j - 1] + 1) / 2;

    Random random(42);
    Image gray;
    gray.reserve(n * n);
    for (int y = 0; y < n; y++)
        for (int x = 0; x < n; x++)
            gray.push_back(0.75 * (static_cast<double>(x + y) / (2 * n)) + 0.25 * random.uniform());

    int span = 256 * (levels - 1);
    std::vector<double> remap(2 * span + 1);
    for (int i = 0; i <= 2 * span; i++) {
        double t = static_cast<double>(i - span) / 256;
        remap[i] = t / (1 + t * t) / (levels - 1);
    }

    std::vector<Image> input{gray}, output;
    for (int j = 1; j < depth; j++) input.push_back(downsample(input[j - 1], sizes[j - 1]));
    for (int size : sizes) output.emplace_back(size * size);

    for (int k = 0; k < levels; k++) {
        Image g(n * n);
        for (int i = 0; i < n * n; i++)
            g[i] = gray[i] + remap[static_cast<int>(gray[i] * (levels - 1) * 256) + 256 * (levels - 1 - k)];
        for (int j = 0; j < depth; j++) {
            Image coarse, up;
            if (j + 1 < depth) {
                coarse = downsample(g, sizes[j]);
                up = upsample(coarse, sizes[j + 1], sizes[j]);
            }
            for (int i = 0; i < sizes[j] * sizes[j]; i++) {
                double detail = up.empty() ? g[i] : g[i] - up[i];
                double level = input[j][i] * (levels - 1);
                int low = std::min(static_cast<int>(level), levels - 2);
                double above = level - low;
                if (k == low) output[j][i] += (1 - above) * detail;
                else if (k == low + 1) output[j][i] += above * detail;
            }
            g = std::move(coarse);
        }
    }

    for (int j = depth - 2; j >= 0; j--) {
        Image up = upsample(output[j + 1], sizes[j + 1], sizes[j]);
        for (int i = 0; i < sizes[j] * sizes[j]; i++) output[j][i] += up[i];
    }

    std::int64_t sum = 0;
    for (double v : output[0]) sum += static_cast<std::int64_t>(std::clamp(v, 0.0, 1.0) * 255 + 0.5);
    std::println("{}", sum);
}
