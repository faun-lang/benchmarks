// Sorted map: insert, look up, visit in ranges and remove keys in a map that keeps them in order.
#include <cstdint>
#include <limits>
#include <map>
#include <print>
#include <string>

std::uint64_t mix(std::uint64_t i) {
    std::uint64_t z = i + 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) * 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::map<std::uint64_t, std::uint64_t> map;
    for (std::uint64_t i = 0; i < n; i++) map[mix(i)] = i;

    for (std::uint64_t j = 0; j < n; j++) {
        map.erase(mix(mix(3 * n + j) % n));
        map[mix(n + j)] = n + j;
    }

    std::uint64_t count = 0, sum = 0;
    for (std::uint64_t j = 0; j < n; j++) {
        if (auto it = map.find(mix(mix(4 * n + j) % (3 * n))); it != map.end()) {
            count++;
            sum += it->second;
        }
    }
    std::println("found {} {}", count, sum);

    const std::uint64_t largest = std::numeric_limits<std::uint64_t>::max(), width = largest / n * 10;
    count = sum = 0;
    for (std::uint64_t j = 0; j < n / 4; j++) {
        std::uint64_t low = mix(5 * n + j) % (largest - width);
        auto end = map.lower_bound(low + width);
        for (auto it = map.lower_bound(low); it != end; ++it) {
            count++;
            sum += it->second;
        }
    }
    std::println("in ranges {} {}", count, sum);

    sum = 0;
    for (int i = 0; i < 10; i++)
        for (const auto& [key, value] : map) sum = sum * 31 + value;
    std::println("walked {} {}", map.size(), sum);
}
