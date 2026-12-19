// Quicksort: sort numbers, and print the smallest, the middle and the largest.
#include <cstdint>
#include <iostream>
#include <print>
#include <span>
#include <utility>
#include <vector>

template <typename T>
void sort(std::span<T> items) {
    if (items.size() < 2) return;
    std::size_t middle = 0;
    for (std::size_t i = 1; i < items.size(); i++)
        if (items[i] < items[0]) std::swap(items[i], items[++middle]);
    std::swap(items[0], items[middle]);
    sort(items.first(middle));
    sort(items.subspan(middle + 1));
}

int main() {
    std::ios::sync_with_stdio(false);
    std::vector<std::uint64_t> numbers;
    for (std::uint64_t number; std::cin >> number;) numbers.push_back(number);
    if (numbers.empty()) return 1;
    sort(std::span(numbers));
    for (std::size_t at : {std::size_t{0}, numbers.size() / 2, numbers.size() - 1})
        std::println("{}", numbers[at]);
}
