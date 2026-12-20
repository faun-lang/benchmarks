// CSV stats: print the mean and standard deviation of each column of weather readings.
#include <charconv>
#include <cmath>
#include <iostream>
#include <print>
#include <ranges>
#include <string>
#include <string_view>
#include <vector>

int main() {
    std::ios::sync_with_stdio(false);
    std::string header, line;
    if (!std::getline(std::cin, header)) return 1;
    std::vector<std::string_view> names;
    for (auto name : std::views::split(std::string_view(header), ',') | std::views::drop(2))
        names.emplace_back(name);
    std::vector<std::vector<double>> columns(names.size());

    while (std::getline(std::cin, line)) {
        for (auto [values, field] : std::views::zip(columns, std::views::split(line, ',') | std::views::drop(2))) {
            if (field.empty()) continue;
            double value;
            if (std::from_chars(field.data(), field.data() + field.size(), value).ec != std::errc()) return 1;
            values.push_back(value);
        }
    }

    for (auto [name, values] : std::views::zip(names, columns)) {
        double count = values.size(), sum = 0, squares = 0;
        for (double value : values) sum += value;
        double mean = sum / count;
        for (double value : values) squares += (value - mean) * (value - mean);
        std::println("{} mean {:.3f} sd {:.3f} of {}", name, mean, std::sqrt(squares / count), values.size());
    }
}
