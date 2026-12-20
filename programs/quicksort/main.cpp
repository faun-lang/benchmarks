// Quicksort: sort random numbers in place by recursive quicksort.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <print>
#include <span>
#include <string>
#include <utility>
#include <vector>

// Hoare's partition around the middle number, then each part sorted.
void quicksort(std::span<std::uint64_t> numbers) {
    if (numbers.size() < 2) return;
    std::uint64_t pivot = numbers[(numbers.size() - 1) / 2];
    std::size_t i = 0, j = numbers.size() - 1;
    for (;;) {
        while (numbers[i] < pivot) i++;
        while (numbers[j] > pivot) j--;
        if (i >= j) break;
        std::swap(numbers[i++], numbers[j--]);
    }
    quicksort(numbers.first(j + 1));
    quicksort(numbers.subspan(j + 1));
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000;
    std::vector<std::uint64_t> numbers(n);
    std::uint64_t x = 0;
    for (auto& number : numbers) number = x = x * 6364136223846793005u + 1442695040888963407u;

    quicksort(numbers);
    if (!std::ranges::is_sorted(numbers)) {
        std::println("not sorted");
        return 1;
    }
    std::println("{} {} {}", numbers[0], numbers[n / 2], numbers[n - 1]);
}
