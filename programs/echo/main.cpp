// Echo: mix a byte signal with a delayed copy of itself 64 times.
#include <cstdint>
#include <iostream>
#include <numeric>
#include <span>
#include <string>
#include <vector>

void echo(std::span<const std::uint8_t> in, std::span<std::uint8_t> out) {
    for (std::size_t i = 0; i < in.size(); ++i)
        out[i] = i < 4096 ? in[i] : (in[i] + in[i - 4096]) / 2;
}

int main(int argc, char** argv) {
    auto n = argc > 1 ? std::stoull(argv[1]) : 1048576;
    std::vector<std::uint8_t> a(n), b(n);
    std::uint64_t state = 12345;
    for (auto& sample : a) {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        sample = state & 255;
    }
    for (int i = 0; i < 32; ++i) {
        echo(a, b);
        echo(b, a);
    }
    std::cout << std::accumulate(a.begin(), a.end(), std::uint64_t{}) << '\n';
}
