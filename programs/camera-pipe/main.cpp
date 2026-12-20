// Camera pipe: turn a generated Bayer raw image into sharpened 8-bit colour.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <print>
#include <span>
#include <string>
#include <vector>

// The colour matrix at 3700 K in Q8.8, each row's offset last.
constexpr std::array<std::array<int, 4>, 3> matrix{{
    {548, -103, 7, -10220},
    {-96, 373, 61, -7254},
    {-30, -260, 882, -5562},
}};

std::uint64_t next_random(std::uint64_t& state) {
    std::uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Smooth gradients in tiles, mosaiced green-red over blue-green, with noise and hot pixels.
std::vector<std::uint16_t> generate(int n) {
    std::vector<std::uint16_t> raw;
    raw.reserve(n * n);
    std::uint64_t state = 0;
    for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
            int base;
            if (x % 2 == y % 2) base = 32 + 768 * y / n;
            else if (y % 2 == 0) base = 32 + 768 * x / n;
            else base = 32 + 384 * (x + y) / n;
            if ((x / 32 + y / 32) % 2 == 1) base += 160;
            std::uint64_t r = next_random(state);
            raw.push_back(r >> 54 == 0 ? 1023 : base + static_cast<int>(r & 63));
        }
    }
    return raw;
}

int avg(int a, int b) { return (a + b + 1) / 2; }

// Each raw pixel no brighter than the brightest of its four neighbours of the same colour.
std::uint16_t suppressed(const std::vector<std::uint16_t>& raw, int n, int x, int y) {
    int i = y * n + x;
    return std::min(raw[i], std::max({raw[i - 2], raw[i + 2], raw[i - 2 * n], raw[i + 2 * n]}));
}

// Green at red or blue sites, along whichever direction changes least.
int green(int along, int along_next, int across, int across_next) {
    if (std::abs(across - across_next) < std::abs(along - along_next)) return avg(across, across_next);
    return avg(along, along_next);
}

// Gamma 2 and contrast 50, for black at 25 and white at 1023.
const std::array<std::uint8_t, 1024> curve = [] {
    std::array<std::uint8_t, 1024> curve{};
    double b = 2 - std::sqrt(2.0), a = 2 - 2 * b;
    for (int v = 26; v < 1024; v++) {
        double g = std::sqrt((v - 25) / 998.0), z;
        if (g > 0.5) {
            double h = 1 - g;
            z = 1 - (a * h * h + b * h);
        } else {
            z = a * g * g + b * g;
        }
        curve[v] = static_cast<std::uint8_t>(z * 255 + 0.5);
    }
    return curve;
}();

// Colour-correct a demosaiced pixel and look each channel up in the curve.
void put(std::span<std::uint8_t> out, int r, int g, int b) {
    for (int c = 0; c < 3; c++) {
        const auto& row = matrix[c];
        int v = (row[3] + row[0] * r + row[1] * g + row[2] * b) >> 8;
        out[c] = curve[std::clamp(v, 0, 1023)];
    }
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 1024;
    std::vector<std::uint16_t> raw = generate(n);

    int p = (n - 4) / 2;
    std::vector<std::uint16_t> gr(p * p), rr(p * p), bb(p * p), gb(p * p);
    for (int y = 0; y < p; y++) {
        for (int x = 0; x < p; x++) {
            int i = y * p + x, rx = 2 * x + 2, ry = 2 * y + 2;
            gr[i] = suppressed(raw, n, rx, ry);
            rr[i] = suppressed(raw, n, rx + 1, ry);
            bb[i] = suppressed(raw, n, rx, ry + 1);
            gb[i] = suppressed(raw, n, rx + 1, ry + 1);
        }
    }

    std::vector<std::uint16_t> g_r(p * p), g_b(p * p);
    for (int y = 1; y < p - 1; y++) {
        for (int x = 1; x < p - 1; x++) {
            int i = y * p + x;
            g_r[i] = green(gb[i - p], gb[i], gr[i + 1], gr[i]);
            g_b[i] = green(gr[i + p], gr[i], gb[i - 1], gb[i]);
        }
    }

    int m = n - 12;
    std::vector<std::uint8_t> image(m * m * 3);
    for (int y = 2; y < p - 2; y++) {
        for (int x = 2; x < p - 2; x++) {
            int i = y * p + x;
            int r_gr = gr[i] - avg(g_r[i], g_r[i - 1]) + avg(rr[i - 1], rr[i]);
            int b_gr = gr[i] - avg(g_b[i], g_b[i - p]) + avg(bb[i], bb[i - p]);
            int r_gb = gb[i] - avg(g_r[i], g_r[i + p]) + avg(rr[i], rr[i + p]);
            int b_gb = gb[i] - avg(g_b[i], g_b[i + 1]) + avg(bb[i], bb[i + 1]);

            int down_left = i + p - 1;
            int r_b = g_b[i] - avg(g_r[i], g_r[down_left]) + avg(rr[i], rr[down_left]);
            if (std::abs(rr[i] - rr[down_left]) >= std::abs(rr[i - 1] - rr[i + p]))
                r_b = g_b[i] - avg(g_r[i - 1], g_r[i + p]) + avg(rr[i - 1], rr[i + p]);
            int up_right = i - p + 1;
            int b_r = g_r[i] - avg(g_b[i], g_b[up_right]) + avg(bb[i], bb[up_right]);
            if (std::abs(bb[i] - bb[up_right]) >= std::abs(bb[i + 1] - bb[i - p]))
                b_r = g_r[i] - avg(g_b[i + 1], g_b[i - p]) + avg(bb[i + 1], bb[i - p]);

            auto top = std::span(image).subspan(((2 * y - 4) * m + 2 * x - 4) * 3);
            auto bottom = top.subspan(3 * m);
            put(top, r_gr, gr[i], b_gr);
            put(top.subspan(3), rr[i], g_r[i], b_r);
            put(bottom, r_b, g_b[i], bb[i]);
            put(bottom.subspan(3), r_gb, gb[i], b_gb);
        }
    }

    // Sharpen by the image less its [1 2 1] blur, and sum and hash what comes out.
    std::array<std::uint64_t, 3> sums{};
    std::uint64_t hash = 0xcbf29ce484222325;
    auto blurred = [&](int i) { return avg(avg(image[i - 3 * m], image[i + 3 * m]), image[i]); };
    for (int y = 1; y < m - 1; y++) {
        for (int x = 1; x < m - 1; x++) {
            for (int c = 0; c < 3; c++) {
                int i = (y * m + x) * 3 + c;
                int unsharp = avg(avg(blurred(i - 3), blurred(i + 3)), blurred(i));
                int v = std::clamp(2 * image[i] - unsharp, 0, 255);
                sums[c] += v;
                hash = (hash ^ v) * 0x100000001b3;
            }
        }
    }
    std::println("{} {} {}", sums[0], sums[1], sums[2]);
    std::println("{}", hash);
}
