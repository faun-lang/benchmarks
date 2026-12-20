// Sort shapes: sort random, repetitive, ascending and descending numbers with the library's sort.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <print>
#include <string>
#include <vector>

enum class Shape { random, duplicates, ascending, descending };

std::vector<std::uint64_t> numbers(std::uint64_t n, Shape shape) {
    std::vector<std::uint64_t> numbers(n);
    std::uint64_t seed = 42;
    for (std::uint64_t i = 0; i < n; i++) {
        seed = seed * 48271 % 2147483647;
        switch (shape) {
        case Shape::random: numbers[i] = seed; break;
        case Shape::duplicates: numbers[i] = seed % 7; break;
        case Shape::ascending: numbers[i] = i; break;
        case Shape::descending: numbers[i] = n - i; break;
        }
    }
    return numbers;
}

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    for (Shape shape : {Shape::random, Shape::duplicates, Shape::ascending, Shape::descending}) {
        auto sorted = numbers(n, shape);
        std::ranges::sort(sorted);
        std::uint64_t checksum = 0;
        for (std::size_t i = 0; i < sorted.size(); i++) checksum += sorted[i] * (i + 1);
        std::println("{}", checksum);
    }
}
