// K-nucleotide: count every run of k bases of a DNA sequence in a hash map.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <iostream>
#include <print>
#include <string>
#include <string_view>
#include <unordered_map>
#include <utility>
#include <vector>

std::uint64_t code(char base) {
    switch (base) {
    case 'A': case 'a': return 0;
    case 'C': case 'c': return 1;
    case 'G': case 'g': return 2;
    default: return 3;
    }
}

// Each run of k bases is keyed by its bases, two bits each.
std::unordered_map<std::uint64_t, std::uint32_t> count(const std::vector<std::uint64_t>& sequence, std::size_t k) {
    std::uint64_t key = 0, mask = (std::uint64_t{1} << 2 * k) - 1;
    std::unordered_map<std::uint64_t, std::uint32_t> counts;
    for (std::size_t i = 0; i < sequence.size(); i++) {
        key = (key << 2 | sequence[i]) & mask;
        if (i + 1 >= k) counts[key]++;
    }
    return counts;
}

void print_frequencies(const std::vector<std::uint64_t>& sequence, std::size_t k) {
    auto map = count(sequence, k);
    std::vector<std::pair<std::uint64_t, std::uint32_t>> counts(map.begin(), map.end());
    // The most frequent first, and those as frequent in order of their bases.
    std::ranges::sort(counts, [](const auto& a, const auto& b) {
        return a.second != b.second ? a.second > b.second : a.first < b.first;
    });
    double total = sequence.size() - k + 1;
    for (auto [key, count] : counts) {
        std::string run(k, ' ');
        for (std::size_t j = 0; j < k; j++) run[j] = "ACGT"[key >> 2 * (k - 1 - j) & 3];
        std::println("{} {:.3f}", run, 100.0 * count / total);
    }
    std::println();
}

void print_count(const std::vector<std::uint64_t>& sequence, std::string_view run) {
    std::uint64_t key = 0;
    for (char base : run) key = key << 2 | code(base);
    auto counts = count(sequence, run.size());
    auto found = counts.find(key);
    std::println("{}\t{}", found == counts.end() ? 0 : found->second, run);
}

int main() {
    std::ios::sync_with_stdio(false);
    std::string line;
    while (std::getline(std::cin, line) && !line.starts_with(">THREE")) {}
    std::vector<std::uint64_t> sequence;
    while (std::getline(std::cin, line) && !line.starts_with('>')) {
        for (char base : line) sequence.push_back(code(base));
    }

    print_frequencies(sequence, 1);
    print_frequencies(sequence, 2);
    for (std::string_view run : {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"})
        print_count(sequence, run);
}
