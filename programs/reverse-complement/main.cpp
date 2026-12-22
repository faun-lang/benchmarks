// Reverse-complement: write each DNA record as its strand's other half, back to front.
#include <algorithm>
#include <array>
#include <cctype>
#include <cstddef>
#include <iostream>
#include <string>
#include <string_view>

std::array<char, 256> complements() {
    constexpr std::string_view codes = "ACGTUMRWSYKVHDBN", others = "TGCAAKYWSRMBDHVN";
    std::array<char, 256> table;
    for (std::size_t i = 0; i < table.size(); i++) table[i] = static_cast<char>(i);
    for (std::size_t i = 0; i < codes.size(); i++) {
        table[codes[i]] = others[i];
        table[std::tolower(codes[i])] = others[i];
    }
    return table;
}

void print_reversed(std::string& bases, const std::array<char, 256>& table) {
    std::ranges::reverse(bases);
    for (char& base : bases) base = table[static_cast<unsigned char>(base)];
    for (std::size_t i = 0; i < bases.size(); i += 60) std::cout << std::string_view(bases).substr(i, 60) << '\n';
}

int main() {
    std::ios::sync_with_stdio(false);
    const auto table = complements();
    std::string bases;
    for (std::string line; std::getline(std::cin, line);) {
        if (line.starts_with('>')) {
            print_reversed(bases, table);
            bases.clear();
            std::cout << line << '\n';
        } else {
            bases += line;
        }
    }
    print_reversed(bases, table);
}
