// Havlak: find the loops of random control-flow graphs by Havlak's algorithm.
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <print>
#include <string>
#include <utility>
#include <vector>

constexpr int outer_loops = 50;

using Link = std::pair<int, int>;

// A loop of ten blocks, three loops deep, as links between offsets from its first.
constexpr Link base_loop[] = {
    {0, 1}, {1, 2}, {1, 3}, {2, 4}, {3, 4}, {4, 5}, {5, 6}, {5, 7},
    {6, 8}, {7, 8}, {8, 9}, {8, 5}, {4, 1}, {9, 0}, {9, 10},
};

using Lists = std::vector<std::vector<int>>;

class SplitMix64 {
    std::uint64_t state = 0;

public:
    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

// A loop from block `at` holding base loops and loops like itself, nested at
// most five deep; returns the block after it.
int nest(std::vector<Link>& links, SplitMix64& random, int at, int depth) {
    int top = at++;
    links.emplace_back(top, at);
    for (int children = 1 + random.next() % 6; children > 0; children--) {
        if (random.next() % 4 == 0 && depth < 5) {
            at = nest(links, random, at, depth + 1);
        } else {
            for (auto [from, to] : base_loop) links.emplace_back(at + from, at + to);
            at += 10;
        }
    }
    links.emplace_back(at, at + 1);
    links.emplace_back(at, top);
    return at + 1;
}

// Depth-first numbering: each block's number, the blocks in the order numbered,
// and the last number beneath each.
struct Search {
    std::vector<int> number, order, last;

    explicit Search(const Lists& successors)
        : number(successors.size(), -1), last(successors.size()) {
        order.reserve(successors.size());
        visit(successors, 0);
    }

    void visit(const Lists& successors, int at) {
        int here = order.size();
        number[at] = here;
        order.push_back(at);
        for (int next : successors[at])
            if (number[next] < 0) visit(successors, next);
        last[here] = order.size() - 1;
    }
};

int find(std::vector<int>& parent, int x) {
    if (parent[x] != x) parent[x] = find(parent, parent[x]);
    return parent[x];
}

struct Loops {
    std::uint64_t count = 0, depths = 0;
};

// Adds the number of loops in the graph and the sum of their depths.
void find_loops(const Lists& successors, const Lists& predecessors, Loops& loops) {
    int count = successors.size();
    auto [number, order, last] = Search(successors);

    // Each block's predecessors by number: back from beneath it, or other.
    Lists back(count), other(count);
    for (int w = 0; w < count; w++) {
        for (int predecessor : predecessors[order[w]]) {
            int v = number[predecessor];
            (w <= v && v <= last[w] ? back : other)[w].push_back(v);
        }
    }

    std::vector<int> parent(count);
    std::iota(parent.begin(), parent.end(), 0);
    std::vector<int> header = parent;
    std::vector<bool> pooled(count), is_header(count);
    for (int w = count - 1; w >= 0; w--) {
        std::vector<int> pool;
        for (int v : back[w]) {
            if (v == w) {
                is_header[w] = true;
                continue;
            }
            int x = find(parent, v);
            if (!pooled[x]) {
                pooled[x] = true;
                pool.push_back(x);
            }
        }
        for (std::size_t i = 0; i < pool.size(); i++) {
            for (int y : other[pool[i]]) {
                y = find(parent, y);
                // A block outside the header's subtree would make the loop irreducible.
                if (y != w && w <= y && y <= last[w] && !pooled[y]) {
                    pooled[y] = true;
                    pool.push_back(y);
                }
            }
        }
        if (!pool.empty()) is_header[w] = true;
        for (int x : pool) parent[x] = header[x] = w;
    }

    // A header's own header was numbered before it, so its depth is known.
    std::vector<int> depth(count);
    for (int w = 0; w < count; w++) {
        depth[w] = header[w] == w ? 1 : depth[header[w]] + 1;
        if (is_header[w]) {
            loops.count++;
            loops.depths += depth[w];
        }
    }
}

int main(int argc, char** argv) {
    int rounds = argc > 1 ? std::stoi(argv[1]) : 1;
    SplitMix64 random;
    Loops loops;
    for (int round = 0; round < rounds; round++) {
        std::vector<Link> links{{0, 2}};
        int at = 2;
        for (int i = 0; i < outer_loops; i++) at = nest(links, random, at, 1);
        links.emplace_back(at, 1);

        Lists successors(at + 1), predecessors(at + 1);
        for (auto [from, to] : links) {
            successors[from].push_back(to);
            predecessors[to].push_back(from);
        }
        find_loops(successors, predecessors, loops);
    }
    std::println("{} {}", loops.count, loops.depths);
}
