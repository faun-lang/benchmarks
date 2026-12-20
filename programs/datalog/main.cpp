// Datalog: compute the transitive closure of a random graph by semi-naive evaluation.
#include <algorithm>
#include <cstdint>
#include <print>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

constexpr std::uint32_t block = 64;

struct Random {
    std::uint64_t state = 0;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

// The standard library has no hash for a pair, so a pair (x, y) is kept as the number x * 2^32 + y.
std::uint64_t pair(std::uint64_t x, std::uint64_t y) { return x << 32 | y; }

int main(int argc, char** argv) {
    std::uint32_t n = argc > 1 ? std::stoul(argv[1]) : 1000;
    Random random;
    std::unordered_map<std::uint32_t, std::vector<std::uint32_t>> edge;
    std::unordered_set<std::uint64_t> path;
    std::vector<std::uint64_t> delta;
    std::uint64_t checksum = 0;
    for (std::uint32_t x = 0; x < n; x++) {
        std::uint32_t start = x / block * block, size = std::min(n - start, block);
        for (std::uint64_t k = random.next() % 3 + 1; k > 0; k--) {
            std::uint32_t y = start + random.next() % size;
            edge[x].push_back(y);
            if (path.insert(pair(x, y)).second) {
                delta.push_back(pair(x, y));
                checksum += std::uint64_t(x) * y;
            }
        }
    }

    unsigned rounds = 0;
    while (!delta.empty()) {
        rounds++;
        std::vector<std::uint64_t> fresh;
        for (std::uint64_t xy : delta) {
            std::uint64_t x = xy >> 32;
            for (std::uint64_t z : edge.at(xy & 0xffffffff)) {
                if (path.insert(pair(x, z)).second) {
                    fresh.push_back(pair(x, z));
                    checksum += x * z;
                }
            }
        }
        delta = std::move(fresh);
    }
    std::println("{} {} {}", path.size(), rounds, checksum);
}
