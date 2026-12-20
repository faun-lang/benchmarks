// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <print>
#include <string>
#include <utility>
#include <vector>

struct Edge {
    std::uint64_t weight;
    std::uint32_t from, to;
};

struct SplitMix64 {
    std::uint64_t state = 0;

    std::uint64_t next() {
        state += 0x9e3779b97f4a7c15;
        std::uint64_t z = state;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

// Path halving: each node passed points to its grandparent.
std::uint32_t find(std::vector<std::uint32_t>& parent, std::uint32_t x) {
    while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    return x;
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    SplitMix64 random;
    std::vector<Edge> edges(4 * n);
    for (auto& edge : edges) {
        edge.from = random.next() % n;
        edge.to = random.next() % n;
        edge.weight = random.next() % 1000000;
    }
    std::ranges::sort(edges, {}, &Edge::weight);

    std::vector<std::uint32_t> parent(n), size(n, 1);
    std::iota(parent.begin(), parent.end(), 0);
    std::uint64_t total = 0;
    std::size_t joined = 0;
    for (const Edge& edge : edges) {
        std::uint32_t a = find(parent, edge.from), b = find(parent, edge.to);
        if (a == b) continue;
        if (size[a] < size[b]) std::swap(a, b);
        parent[b] = a;
        size[a] += size[b];
        total += edge.weight;
        joined++;
    }
    std::println("{} {} {}", total, joined, n - joined);
}
