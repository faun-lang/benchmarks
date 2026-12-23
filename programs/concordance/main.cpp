// Concordance: list the words of a text in alphabetical order, each with the lines it is on.
#include <cctype>
#include <cstddef>
#include <iostream>
#include <iterator>
#include <map>
#include <string>
#include <vector>

int main() {
    std::ios::sync_with_stdio(false);
    std::map<std::string, std::vector<std::size_t>> index;
    std::string text, word;
    for (std::size_t line = 1; std::getline(std::cin, text); line++) {
        text += '\n';
        for (unsigned char c : text) {
            // A word is a run of letters, and any character past ASCII is one.
            if (std::isalpha(c) || c >= 128) {
                word += std::tolower(c);
            } else if (!word.empty()) {
                auto& lines = index[word];
                if (lines.empty() || lines.back() != line) lines.push_back(line);
                word.clear();
            }
        }
    }

    for (const auto& [word, lines] : index) {
        std::cout << word;
        for (auto line : lines) std::cout << ' ' << line;
        std::cout << '\n';
    }

    std::ptrdiff_t most = 0;
    std::string start;
    for (char a = 'a'; a <= 'z'; a++) {
        for (char b = 'a'; b <= 'z'; b++) {
            std::string low{a, b}, high{a, static_cast<char>(b + 1)};
            auto count = std::distance(index.lower_bound(low), index.lower_bound(high));
            if (count > most) {
                most = count;
                start = low;
            }
        }
    }
    std::cout << "most start with " << start << ": " << most << '\n';
}
