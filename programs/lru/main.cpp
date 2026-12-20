// LRU: a cache of fixed capacity that evicts the least recently used entry.
#include <cstddef>
#include <cstdint>
#include <optional>
#include <print>
#include <string>
#include <unordered_map>
#include <vector>

constexpr std::size_t capacity = 32768;
constexpr std::uint64_t keys = 65536;

struct Entry {
    std::uint32_t key = 0, value = 0;
    std::size_t previous = 0, next = 0;
};

// The entries are linked by their indices in a list from the most recently
// used to the least, around entry 0, which holds no key.
class Lru {
public:
    Lru() : entries(1) {
        entries.reserve(capacity + 1);
        index.reserve(capacity);
    }

    std::optional<std::uint32_t> get(std::uint32_t key) {
        auto found = index.find(key);
        if (found == index.end()) return std::nullopt;
        std::size_t e = found->second;
        unlink(e);
        push_front(e);
        return entries[e].value;
    }

    void put(std::uint32_t key, std::uint32_t value) {
        std::size_t e;
        if (auto found = index.find(key); found != index.end()) {
            e = found->second;
            unlink(e);
        } else if (entries.size() <= capacity) {
            e = entries.size();
            entries.emplace_back();
            index.emplace(key, e);
        } else {
            e = entries[0].previous;
            unlink(e);
            index.erase(entries[e].key);
            index.emplace(key, e);
        }
        entries[e].key = key;
        entries[e].value = value;
        push_front(e);
    }

private:
    std::vector<Entry> entries;
    std::unordered_map<std::uint32_t, std::size_t> index;

    void unlink(std::size_t e) {
        entries[entries[e].previous].next = entries[e].next;
        entries[entries[e].next].previous = entries[e].previous;
    }

    void push_front(std::size_t e) {
        std::size_t first = entries[0].next;
        entries[e].previous = 0;
        entries[e].next = first;
        entries[first].previous = e;
        entries[0].next = e;
    }
};

int main(int argc, char** argv) {
    std::uint32_t steps = argc > 1 ? std::stoul(argv[1]) : 100000;
    std::uint64_t seed = 0;
    auto random_key = [&] {
        seed = seed * 6364136223846793005u + 1442695040888963407u;
        return std::uint32_t((seed >> 32) % keys);
    };
    Lru cache;
    std::uint64_t hits = 0, misses = 0, sum = 0;
    for (std::uint32_t step = 0; step < steps; step++) {
        if (auto value = cache.get(random_key())) {
            hits++;
            sum += *value;
        } else {
            misses++;
        }
        cache.put(random_key(), step);
    }
    std::println("{} {} {}", hits, misses, sum);
}
