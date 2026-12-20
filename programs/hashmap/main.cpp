// Hashmap: put, delete and look up keys in a hash table of its own, open addressing with linear probing.
#include <cstddef>
#include <cstdint>
#include <optional>
#include <print>
#include <string>
#include <utility>
#include <vector>

// SplitMix64's finalizer.
std::uint64_t mix(std::uint64_t key) {
    key = (key ^ key >> 30) * 0xbf58476d1ce4e5b9;
    key = (key ^ key >> 27) * 0x94d049bb133111eb;
    return key ^ key >> 31;
}

class Table {
    struct Slot {
        enum class State { empty, full, deleted } state = State::empty;
        std::uint64_t key = 0, value = 0;
    };

    std::vector<Slot> slots;
    std::size_t used = 0;

    // The slot that holds `key`, or else the empty slot where it would go.
    std::size_t probe(std::uint64_t key) const {
        std::size_t mask = slots.size() - 1;
        for (std::size_t i = mix(key) & mask;; i = (i + 1) & mask) {
            const Slot& slot = slots[i];
            if (slot.state == Slot::State::empty || (slot.state == Slot::State::full && slot.key == key)) return i;
        }
    }

    void grow() {
        std::vector<Slot> old = std::exchange(slots, std::vector<Slot>(2 * slots.size()));
        used = 0;
        for (const Slot& slot : old)
            if (slot.state == Slot::State::full) put(slot.key, slot.value);
    }

public:
    explicit Table(std::size_t capacity) : slots(capacity) {}

    void put(std::uint64_t key, std::uint64_t value) {
        if (used * 10 >= slots.size() * 7) grow();
        Slot& slot = slots[probe(key)];
        if (slot.state == Slot::State::empty) used++;
        slot = {Slot::State::full, key, value};
    }

    void erase(std::uint64_t key) {
        Slot& slot = slots[probe(key)];
        if (slot.state == Slot::State::full) slot.state = Slot::State::deleted;
    }

    std::optional<std::uint64_t> get(std::uint64_t key) const {
        const Slot& slot = slots[probe(key)];
        if (slot.state == Slot::State::full) return slot.value;
        return std::nullopt;
    }
};

int main(int argc, char** argv) {
    std::uint64_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    Table table(16);
    for (std::uint64_t key = 0; key < n; key++) table.put(key, 2 * key);
    for (std::uint64_t key = 0; key < n; key += 2) table.erase(key);
    for (std::uint64_t key = n; key < n + n / 2; key++) table.put(key, 2 * key);

    std::uint64_t found = 0, sum = 0;
    for (std::uint64_t key = 0; key < n + n / 2; key++) {
        if (auto value = table.get(key)) {
            found++;
            sum += *value;
        }
    }
    std::println("{} {}", found, sum);
}
