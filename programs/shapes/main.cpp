// Shapes: add up the areas of the shapes described, a line each.
#include <charconv>
#include <cstdint>
#include <iostream>
#include <optional>
#include <print>
#include <ranges>
#include <string>
#include <string_view>
#include <variant>
#include <vector>

struct Square {
    std::uint64_t side;
};
struct Rectangle {
    std::uint64_t width, height;
};
struct Triangle {
    std::uint64_t base, height;
};
using Shape = std::variant<Square, Rectangle, Triangle>;

template <class... F> struct overloaded : F... {
    using F::operator()...;
};

std::optional<std::uint64_t> number(std::string_view word) {
    std::uint64_t n;
    auto [end, error] = std::from_chars(word.data(), word.data() + word.size(), n);
    if (error != std::errc{} || end != word.data() + word.size()) return std::nullopt;
    return n;
}

// No shape where the line is malformed.
std::optional<Shape> parse(std::string_view line) {
    std::vector<std::string_view> words;
    for (auto word : std::views::split(line, ' ')) words.emplace_back(word);
    if (words.size() == 2 && words[0] == "square") {
        if (auto side = number(words[1])) return Square{*side};
    } else if (words.size() == 3) {
        auto a = number(words[1]), b = number(words[2]);
        if (!a || !b) return std::nullopt;
        if (words[0] == "rectangle") return Rectangle{*a, *b};
        if (words[0] == "triangle") return Triangle{*a, *b};
    }
    return std::nullopt;
}

std::uint64_t area(const Shape& shape) {
    return std::visit(overloaded{
                          [](const Square& s) { return s.side * s.side; },
                          [](const Rectangle& r) { return r.width * r.height; },
                          [](const Triangle& t) { return t.base * t.height / 2; },
                      },
                      shape);
}

int main() {
    std::ios::sync_with_stdio(false);
    std::uint64_t total = 0, bad = 0;
    for (std::string line; std::getline(std::cin, line);) {
        if (auto shape = parse(line)) total += area(*shape);
        else bad++;
    }
    std::println("total area {}\nbad lines {}", total, bad);
}
