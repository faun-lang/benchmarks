// Dijkstra: find the shortest paths from one node through a random graph with a binary heap.
#include <algorithm>
#include <cstdint>
#include <functional>
#include <limits>
#include <numeric>
#include <print>
#include <queue>
#include <string>
#include <utility>
#include <vector>

constexpr std::size_t degree = 6;

struct Edge {
    std::uint32_t to, weight;
};

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::uint64_t seed = 0;
    auto random = [&] {
        seed = seed * 6364136223846793005u + 1442695040888963407u;
        return static_cast<std::uint32_t>(seed >> 32);
    };
    std::vector<Edge> edges;
    edges.reserve(n * degree);
    for (std::size_t u = 0; u < n; u++) {
        for (std::size_t k = 0; k < degree; k++) {
            std::uint32_t to = k == 0 ? (u + 1) % n : random() % n;
            edges.push_back({to, random() % 1000 + 1});
        }
    }

    using Entry = std::pair<std::uint64_t, std::uint32_t>;
    std::priority_queue<Entry, std::vector<Entry>, std::greater<>> heap;
    std::vector<std::uint64_t> distances(n, std::numeric_limits<std::uint64_t>::max());
    distances[0] = 0;
    heap.emplace(0, 0);
    while (!heap.empty()) {
        auto [distance, node] = heap.top();
        heap.pop();
        // A node is pushed again each time a shorter path to it is found.
        if (distance > distances[node]) continue;
        for (std::size_t k = 0; k < degree; k++) {
            Edge edge = edges[node * degree + k];
            std::uint64_t further = distance + edge.weight;
            if (further < distances[edge.to]) {
                distances[edge.to] = further;
                heap.emplace(further, edge.to);
            }
        }
    }

    std::uint64_t sum = std::accumulate(distances.begin(), distances.end(), std::uint64_t{0});
    std::println("{} {}", sum, std::ranges::max(distances));
}
