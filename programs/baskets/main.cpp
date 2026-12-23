// Baskets: add up each small order by product in a hash map of its own, and price it.
#include <cstdint>
#include <print>
#include <string>
#include <unordered_map>

std::uint64_t mix(std::uint64_t i) {
    std::uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::uint64_t products = 0, free = 0, total = 0;
    for (std::uint64_t order = 0; order < n; order++) {
        std::unordered_map<std::uint64_t, std::uint64_t> basket;
        std::uint64_t lines = mix(9 * order) % 8 + 1;
        for (std::uint64_t line = 1; line <= lines; line++) {
            std::uint64_t r = mix(9 * order + line);
            basket[r % 30] += (r >> 32) % 3 + 1;
        }
        products += basket.size();
        for (const auto& [product, quantity] : basket) {
            free += quantity / 3;
            total += (quantity - quantity / 3) * (99 + 50 * product);
        }
    }
    std::println("products {}\nfree {}\ntotal {}", products, free, total);
}
