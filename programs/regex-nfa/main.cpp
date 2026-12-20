// Regex NFA: match generated log lines against a regular expression by stepping a Thompson NFA's set of states over each byte.
#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>
#include <print>
#include <span>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

enum class Op { range, split, jump, match };

struct Inst {
    Op op;
    int a = 0, b = 0;
};

using enum Op;

// .*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+
constexpr std::array<Inst, 29> program{{
    {split, 1, 3}, {range, 0, 255}, {jump, 0},
    {split, 4, 8}, {range, 'e', 'e'}, {range, 'r', 'r'}, {range, 'r', 'r'}, {jump, 12},
    {range, 'w', 'w'}, {range, 'a', 'a'}, {range, 'r', 'r'}, {range, 'n', 'n'},
    {range, '0', '9'}, {split, 12, 14},
    {range, ':', ':'},
    {range, 'a', 'z'}, {split, 15, 17},
    {split, 18, 21}, {range, 'd', 'd'}, {range, 'x', 'x'}, {jump, 23}, {range, 'v', 'v'}, {range, 'k', 'k'},
    {split, 24, 26}, {range, '0', '9'}, {jump, 27}, {range, 'a', 'f'}, {split, 23, 28},
    {match},
}};

constexpr std::array<std::string_view, 8> entries{
    "err42:shddx3f", "warn7:qvk0a", "err:shddx3f", "note42:shddx3f",
    "warn13_shddx3f", "err5:shdgl3f", "warn99:vk", "err1:abvkf",
};

// Adds state `s` to the set, following splits and jumps.
void add(std::vector<int>& set, int s) {
    const Inst& inst = program[s];
    switch (inst.op) {
    case split:
        add(set, inst.a);
        add(set, inst.b);
        break;
    case jump:
        add(set, inst.a);
        break;
    default:
        if (std::ranges::find(set, s) == set.end()) set.push_back(s);
    }
}

bool matches(std::span<const std::uint8_t> line) {
    std::vector<int> current, next;
    add(current, 0);
    for (std::uint8_t byte : line) {
        for (int s : current) {
            const Inst& inst = program[s];
            if (inst.op == match) return true;
            if (inst.op == range && inst.a <= byte && byte <= inst.b) add(next, s + 1);
        }
        std::swap(current, next);
        next.clear();
    }
    return std::ranges::any_of(current, [](int s) { return program[s].op == match; });
}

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
    std::uint64_t lines = argc > 1 ? std::stoull(argv[1]) : 1000;
    SplitMix64 random;
    std::uint64_t matched = 0, sum = 0;
    std::array<std::uint8_t, 64> line;
    for (std::uint64_t n = 0; n < lines; n++) {
        std::uint64_t r = random.next();
        for (std::size_t i = 0; i < line.size(); i++) line[i] = 'a' + (r + 7 * i) % 26;
        std::ranges::copy(entries[r >> 8 & 7], line.begin() + (r >> 16) % 32);
        if (matches(line)) {
            matched++;
            sum += n;
        }
    }
    std::println("{} {}", matched, sum);
}
