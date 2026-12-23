// Savings: add interest to every account in a hash map, month after month.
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
    std::unordered_map<std::uint64_t, std::uint64_t> accounts;
    for (std::uint64_t i = 0; i < n; i++) accounts[mix(i)] = 100 * (i % 1000 + 1);

    std::uint64_t deposits = n / 100;
    for (std::uint64_t month = 0; month < 120; month++) {
        for (std::uint64_t k = 0; k < deposits; k++) {
            std::uint64_t r = mix(n + month * deposits + k);
            accounts[mix(r % n)] += (r >> 32) % 10000 + 1;
        }
        for (auto& [number, balance] : accounts) balance += balance / 1000;
    }

    std::uint64_t total = 0, checksum = 0;
    for (const auto& [number, balance] : accounts) {
        total += balance;
        checksum += number * balance;
    }
    std::println("accounts {}\ntotal {}\nchecksum {}", accounts.size(), total, checksum);
}
