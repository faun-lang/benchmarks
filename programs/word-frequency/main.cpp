// Word frequency: count the words of a text, and print the twenty most frequent.
#include <algorithm>
#include <cctype>
#include <iostream>
#include <iterator>
#include <print>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

int main() {
    std::ios::sync_with_stdio(false);
    std::unordered_map<std::string, int> counts;
    std::string word;
    for (auto it = std::istreambuf_iterator<char>(std::cin); it != std::istreambuf_iterator<char>(); ++it) {
        unsigned char c = *it;
        // A word is a run of letters, and any character past ASCII is one.
        if (std::isalpha(c) || c >= 128) {
            word += std::tolower(c);
        } else if (!word.empty()) {
            counts[word]++;
            word.clear();
        }
    }
    if (!word.empty()) counts[word]++;

    std::vector<std::pair<std::string, int>> entries(counts.begin(), counts.end());
    // The most frequent first, and words as frequent in order.
    std::ranges::sort(entries, [](const auto& a, const auto& b) {
        return a.second != b.second ? a.second > b.second : a.first < b.first;
    });
    std::println("{} words", entries.size());
    for (std::size_t i = 0; i < entries.size() && i < 20; i++)
        std::println("{}\t{}", entries[i].second, entries[i].first);
}
