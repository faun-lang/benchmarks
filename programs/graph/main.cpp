// Graph: add random edges to a graph one at a time, then search it breadth first from a few vertices.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <print>
#include <queue>
#include <string>
#include <vector>

constexpr std::size_t edges_per_vertex = 4;
constexpr int sources = 4;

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

int main(int argc, char** argv) {
    std::uint32_t n = argc > 1 ? std::stoul(argv[1]) : 1000;
    SplitMix64 random;
    auto vertex = [&] { return std::uint32_t(random.next() % n); };
    std::vector<std::vector<std::uint32_t>> graph(n);
    for (std::size_t i = 0; i < n * edges_per_vertex; i++) {
        std::uint32_t a = vertex(), b = vertex();
        graph[a].push_back(b);
        graph[b].push_back(a);
    }

    std::vector<std::int32_t> distances(n);
    std::queue<std::uint32_t> queue;
    for (int s = 0; s < sources; s++) {
        std::uint32_t source = vertex();
        std::ranges::fill(distances, -1);
        distances[source] = 0;
        queue.push(source);
        std::size_t reached = 0;
        std::uint64_t total = 0;
        while (!queue.empty()) {
            std::uint32_t from = queue.front();
            queue.pop();
            reached++;
            total += distances[from];
            for (std::uint32_t next : graph[from]) {
                if (distances[next] < 0) {
                    distances[next] = distances[from] + 1;
                    queue.push(next);
                }
            }
        }
        std::println("{} {}", reached, total);
    }
}
