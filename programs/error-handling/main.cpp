// Errors that add up: price orders, and explain each that can't be.
#include <charconv>
#include <cstdint>
#include <expected>
#include <fstream>
#include <print>
#include <ranges>
#include <string>
#include <string_view>
#include <vector>

enum class Kind { Malformed, NotANumber, OutOfStock, UnknownItem };

// `about` is the word at fault.
struct OrderError {
    Kind kind;
    std::string about;
};

using Price = std::expected<std::uint64_t, OrderError>;

Price in_stock(std::string_view item) {
    if (item == "apple") return 50;
    if (item == "banana") return 80;
    if (item == "cherry") return 100;
    return std::unexpected(OrderError{Kind::UnknownItem, std::string(item)});
}

Price number(std::string_view text) {
    std::uint64_t number;
    auto [end, error] = std::from_chars(text.data(), text.data() + text.size(), number);
    if (error != std::errc() || end != text.data() + text.size())
        return std::unexpected(OrderError{Kind::NotANumber, std::string(text)});
    return number;
}

Price price(std::string_view order) {
    std::vector<std::string_view> words;
    for (auto word : std::views::split(order, ' ')) words.emplace_back(word);
    if (words.size() != 3) return std::unexpected(OrderError{Kind::Malformed, {}});
    auto stock = in_stock(words[0]);
    if (!stock) return stock;
    auto quantity = number(words[1]);
    if (!quantity) return quantity;
    auto each = number(words[2]);
    if (!each) return each;
    if (*quantity > *stock)
        return std::unexpected(OrderError{Kind::OutOfStock, std::string(words[0])});
    return *quantity * *each;
}

void explain(const OrderError& error) {
    switch (error.kind) {
    case Kind::Malformed: std::println("not an order"); break;
    case Kind::NotANumber: std::println("{} is not a number", error.about); break;
    case Kind::OutOfStock: std::println("not enough of {}", error.about); break;
    case Kind::UnknownItem: std::println("no such item as {}", error.about); break;
    }
}

int main(int argc, char** argv) {
    std::string path = argc > 1 ? argv[1] : "";
    std::ifstream file(path);
    if (!file) {
        std::println(stderr, "can't open {}", path);
        return 1;
    }
    std::uint64_t total = 0;
    std::string order;
    for (std::size_t at = 1; std::getline(file, order); at++) {
        if (auto priced = price(order)) total += *priced;
        else {
            std::print("order {}: ", at);
            explain(priced.error());
        }
    }
    if (file.bad()) {
        std::println(stderr, "can't read {}", path);
        return 1;
    }
    std::println("total {}", total);
}
