// Iterators: filter and map a long sequence of numbers, and sum what is left.
#include <algorithm>
#include <cstdint>
#include <print>
#include <ranges>
#include <string>

std::uint64_t mix(std::uint64_t i) {
    std::uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::println(stderr, "usage: iterators N");
        return 2;
    }
    std::uint64_t n = std::stoull(argv[1]);
    std::uint64_t count = 0, sum = 0, largest = 0;
    for (std::uint64_t round = 0; round < 10; round++) {
        auto chain = std::views::iota(round * n, round * n + n)
                     | std::views::transform([](std::uint64_t i) { return mix(i) % 1000; })
                     | std::views::filter([](std::uint64_t a) { return a % 3 != 0; })
                     | std::views::transform([](std::uint64_t a) { return a * a; })
                     | std::views::enumerate
                     | std::views::filter([](auto pair) { return std::get<0>(pair) % 2 == 0; })
                     | std::views::transform([](auto pair) {
                           auto [k, b] = pair;
                           return b + static_cast<std::uint64_t>(k);
                       });
        for (std::uint64_t c : chain) {
            count++;
            sum += c;
            largest = std::max(largest, c);
        }
    }
    std::println("count {}\nsum {}\nlargest {}", count, sum, largest);
}
