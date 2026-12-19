// Calculator: work out lines such as `let x = 2; x * (3 + 4)`.
#include <cctype>
#include <cstdint>
#include <iostream>
#include <optional>
#include <print>
#include <string>
#include <string_view>
#include <unordered_map>

// Each step returns what it read, or nothing where the line is malformed or
// uses a name never given.
class Parser {
    std::string_view rest;
    std::unordered_map<std::string_view, std::int64_t> names;

    bool accept(std::string_view text) {
        while (rest.starts_with(' ')) rest.remove_prefix(1);
        if (!rest.starts_with(text)) return false;
        rest.remove_prefix(text.size());
        return true;
    }

    template <typename Matches> std::string_view take_while(Matches matches) {
        std::size_t end = 0;
        while (end < rest.size() && matches(static_cast<unsigned char>(rest[end]))) end++;
        auto taken = rest.substr(0, end);
        rest.remove_prefix(end);
        return taken;
    }

    std::optional<std::int64_t> sum() {
        auto total = product();
        while (total) {
            if (accept("+")) {
                auto next = product();
                if (!next) return std::nullopt;
                *total += *next;
            } else if (accept("-")) {
                auto next = product();
                if (!next) return std::nullopt;
                *total -= *next;
            } else {
                break;
            }
        }
        return total;
    }

    std::optional<std::int64_t> product() {
        auto total = atom();
        while (total && accept("*")) {
            auto next = atom();
            if (!next) return std::nullopt;
            *total *= *next;
        }
        return total;
    }

    std::optional<std::int64_t> atom() {
        if (accept("(")) {
            auto value = sum();
            if (!value || !accept(")")) return std::nullopt;
            return value;
        }
        auto digits = take_while(::isdigit);
        if (!digits.empty()) {
            std::int64_t value = 0;
            for (char digit : digits) value = value * 10 + (digit - '0');
            return value;
        }
        auto name = take_while(::isalpha);
        if (auto known = names.find(name); known != names.end()) return known->second;
        return std::nullopt;
    }

public:
    explicit Parser(std::string_view line) : rest(line) {}

    std::optional<std::int64_t> line() {
        while (accept("let ")) {
            auto name = take_while(::isalpha);
            if (!accept("=")) return std::nullopt;
            auto value = sum();
            if (!value || !accept(";")) return std::nullopt;
            names[name] = *value;
        }
        auto value = sum();
        if (!rest.empty()) return std::nullopt;
        return value;
    }
};

int main() {
    std::ios::sync_with_stdio(false);
    for (std::string line; std::getline(std::cin, line);) {
        if (auto value = Parser(line).line()) std::println("{}", *value);
        else std::println("error");
    }
}
