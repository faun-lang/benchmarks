// Aho-Corasick: find every occurrence of many generated patterns in a generated text with one automaton.
#include <cstddef>
#include <cstdint>
#include <print>
#include <ranges>
#include <string>
#include <vector>

constexpr std::size_t letters = 8;
constexpr std::size_t patterns = 2000;

struct Random {
    std::uint64_t state = 0;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    Random random;

    // The trie: node 0 is the root, and a child of 0 means none, since the root is no one's child.
    std::vector<std::uint32_t> next(letters);
    std::vector<std::uint64_t> outputs(1);
    std::vector<std::uint32_t> ending;
    for (std::size_t p = 0; p < patterns; p++) {
        std::size_t length = 4 + random.next() % 8;
        std::uint32_t node = 0;
        for (std::size_t i = 0; i < length; i++) {
            std::size_t c = random.next() % letters;
            if (next[node * letters + c] == 0) {
                next[node * letters + c] = outputs.size();
                next.resize(next.size() + letters);
                outputs.push_back(0);
            }
            node = next[node * letters + c];
        }
        ending.push_back(node);
        outputs[node]++;
    }

    // Breadth first, so a node's failure is settled before its children's;
    // a missing child becomes the failure's child, which makes `next` a complete automaton.
    std::vector<std::uint32_t> fail(outputs.size()), queue;
    for (std::size_t c = 0; c < letters; c++)
        if (next[c] != 0) queue.push_back(next[c]);
    for (std::size_t head = 0; head < queue.size(); head++) {
        std::uint32_t node = queue[head];
        outputs[node] += outputs[fail[node]];
        for (std::size_t c = 0; c < letters; c++) {
            std::uint32_t child = next[node * letters + c], by_fail = next[fail[node] * letters + c];
            if (child == 0) {
                next[node * letters + c] = by_fail;
            } else {
                fail[child] = by_fail;
                queue.push_back(child);
            }
        }
    }

    std::vector<std::uint8_t> text(n + 8);
    for (std::size_t at = 0; at < n; at += 8) {
        std::uint64_t r = random.next();
        for (int i = 0; i < 8; i++) text[at + i] = r >> 8 * i & 7;
    }
    text.resize(n);

    std::uint64_t matches = 0;
    std::vector<std::uint64_t> visits(outputs.size());
    std::uint32_t node = 0;
    for (std::uint8_t letter : text) {
        node = next[node * letters + letter];
        matches += outputs[node];
        visits[node]++;
    }

    // Each visit to a node is a visit to every node on its failure chain; deepest first.
    for (std::uint32_t at : queue | std::views::reverse) visits[fail[at]] += visits[at];
    std::uint64_t checksum = 0;
    for (std::uint32_t end : ending) checksum = checksum * 31 + visits[end];
    std::println("{}\n{}", matches, checksum);
}
