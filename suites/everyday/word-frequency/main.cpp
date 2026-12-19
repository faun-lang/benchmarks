// Word frequency: count the words of a text, and print the most frequent.
#include <algorithm>
#include <cctype>
#include <cstdint>
#include <iostream>
#include <iterator>
#include <print>
#include <ranges>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

int main() {
    std::ios::sync_with_stdio(false);
    std::unordered_map<std::string, std::uint32_t> counts;
    std::string word;
    auto count = [&] {
        if (!word.empty()) counts[word]++;
        word.clear();
    };
    using chars = std::istreambuf_iterator<char>;
    for (unsigned char c : std::ranges::subrange(chars(std::cin), chars())) {
        // A word is a run of letters, and any character past ASCII is one.
        if (std::isalpha(c) || c >= 128) word += std::tolower(c);
        else count();
    }
    count();

    std::vector<std::pair<std::string, std::uint32_t>> entries(counts.begin(), counts.end());
    // The most frequent first, and words as frequent in order.
    std::ranges::sort(entries, [](const auto& a, const auto& b) {
        return a.second != b.second ? a.second > b.second : a.first < b.first;
    });
    std::println("{} words", entries.size());
    for (const auto& [word, count] : entries | std::views::take(20))
        std::println("{}\t{}", count, word);
}
