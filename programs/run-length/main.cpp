// Run-length encoding: write each run of a letter as the letter and a count.
#include <cstddef>
#include <format>
#include <iostream>
#include <print>
#include <string>

std::string encode(const std::string& line) {
    std::string encoded;
    for (std::size_t start = 0, end; start < line.size(); start = end) {
        end = line.find_first_not_of(line[start], start);
        if (end == std::string::npos) end = line.size();
        std::format_to(std::back_inserter(encoded), "{}{}", line[start], end - start);
    }
    return encoded;
}

int main() {
    std::ios::sync_with_stdio(false);
    for (std::string line; std::getline(std::cin, line);) std::println("{}", encode(line));
}
