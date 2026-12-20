// Parser combinators: work out lines of arithmetic with a parser built from combinators.
#include <charconv>
#include <cstdint>
#include <iostream>
#include <optional>
#include <print>
#include <ranges>
#include <string>
#include <string_view>
#include <type_traits>
#include <utility>
#include <vector>

struct Input {
    std::string_view rest;
    std::vector<std::pair<std::string_view, int64_t>> bindings;

    struct Mark {
        std::string_view rest;
        size_t bound;
    };
    Mark mark() const { return {rest, bindings.size()}; }
    void reset(Mark mark) {
        rest = mark.rest;
        bindings.resize(mark.bound);
    }

    void skip_spaces() { rest.remove_prefix(std::min(rest.find_first_not_of(' '), rest.size())); }
};

// A parser is anything called with the input that returns an optional
// value, empty if it fails.
template <typename P> using Result = std::invoke_result_t<P, Input &>;
template <typename P> using Value = Result<P>::value_type;

auto token(std::string_view word) {
    return [=](Input &input) -> std::optional<std::string_view> {
        input.skip_spaces();
        if (!input.rest.starts_with(word)) return std::nullopt;
        input.rest.remove_prefix(word.size());
        return word;
    };
}

template <typename Test> auto span(Test test) {
    return [=](Input &input) -> std::optional<std::string_view> {
        input.skip_spaces();
        auto length = std::ranges::find_if_not(input.rest, test) - input.rest.begin();
        if (length == 0) return std::nullopt;
        auto found = input.rest.substr(0, length);
        input.rest.remove_prefix(length);
        return found;
    };
}

auto number() {
    return [](Input &input) -> std::optional<int64_t> {
        auto digits = span([](char c) { return c >= '0' && c <= '9'; })(input);
        int64_t value;
        if (!digits || std::from_chars(digits->data(), digits->data() + digits->size(), value).ec != std::errc())
            return std::nullopt;
        return value;
    };
}

auto name() { return span([](char c) { return c >= 'a' && c <= 'z'; }); }

// One parser then another, keeping the first's result, the second's, or both.
template <typename A, typename B> auto left(A first, B second) {
    return [=](Input &input) -> Result<A> {
        auto value = first(input);
        if (!value || !second(input)) return std::nullopt;
        return value;
    };
}

template <typename A, typename B> auto right(A first, B second) {
    return [=](Input &input) -> Result<B> {
        if (!first(input)) return std::nullopt;
        return second(input);
    };
}

template <typename A, typename B> auto pair(A first, B second) {
    return [=](Input &input) -> std::optional<std::pair<Value<A>, Value<B>>> {
        auto a = first(input);
        if (!a) return std::nullopt;
        auto b = second(input);
        if (!b) return std::nullopt;
        return std::pair{*a, *b};
    };
}

template <typename A, typename B> auto choice(A first, B second) {
    return [=](Input &input) -> Result<A> {
        auto start = input.mark();
        if (auto value = first(input)) return value;
        input.reset(start);
        return second(input);
    };
}

template <typename P> auto many(P repeated) {
    return [=](Input &input) -> std::optional<std::vector<Value<P>>> {
        std::vector<Value<P>> values;
        auto start = input.mark();
        while (auto value = repeated(input)) {
            values.push_back(*value);
            start = input.mark();
        }
        input.reset(start);
        return values;
    };
}

template <typename P, typename F> auto map(P mapped, F function) {
    return [=](Input &input) { return mapped(input).transform(function); };
}

// One or more operands with an operator between each two, worked out from
// the left, as Parsec's `chainl1`.
template <typename P, typename O> auto chain(P operand, O operation) {
    return [=](Input &input) -> Result<P> {
        auto value = operand(input);
        if (!value) return std::nullopt;
        for (auto start = input.mark();; start = input.mark()) {
            auto apply = operation(input);
            auto next = apply ? operand(input) : std::nullopt;
            if (!next) {
                input.reset(start);
                return value;
            }
            value = (*apply)(*value, *next);
        }
    };
}

// The value bound to the name `name` parses.
template <typename P> auto lookup(P name) {
    return [=](Input &input) -> std::optional<int64_t> {
        auto found = name(input);
        if (!found) return std::nullopt;
        for (auto [bound, value] : input.bindings | std::views::reverse)
            if (bound == *found) return value;
        return std::nullopt;
    };
}

using Operation = int64_t (*)(int64_t, int64_t);

int64_t add(int64_t a, int64_t b) { return uint64_t(a) + uint64_t(b); }
int64_t subtract(int64_t a, int64_t b) { return uint64_t(a) - uint64_t(b); }
int64_t multiply(int64_t a, int64_t b) { return uint64_t(a) * uint64_t(b); }

auto operation(std::string_view symbol, Operation function) {
    return map(token(symbol), [=](std::string_view) { return function; });
}

std::optional<int64_t> expression(Input &input);

std::optional<int64_t> factor(Input &input) {
    return choice(number(), choice(lookup(name()), right(token("("), left(expression, token(")")))))(input);
}

std::optional<int64_t> term(Input &input) { return chain(factor, operation("*", multiply))(input); }

std::optional<int64_t> expression(Input &input) {
    return chain(term, choice(operation("+", add), operation("-", subtract)))(input);
}

// Binds a name to its value for the rest of the line.
std::optional<int64_t> definition(Input &input) {
    auto binding = left(pair(right(token("let"), name()), right(token("="), expression)), token(";"))(input);
    if (!binding) return std::nullopt;
    input.bindings.push_back(*binding);
    return binding->second;
}

std::optional<std::monostate> end(Input &input) {
    input.skip_spaces();
    if (!input.rest.empty()) return std::nullopt;
    return std::monostate{};
}

std::optional<int64_t> line(Input &input) { return right(many(definition), left(expression, end))(input); }

int main() {
    std::ios::sync_with_stdio(false);
    std::string text;
    Input input;
    int64_t lines = 0, wrong = 0, total = 0;
    while (std::getline(std::cin, text)) {
        input.rest = text;
        input.bindings.clear();
        lines++;
        if (auto value = line(input)) total = add(total, *value);
        else wrong++;
    }
    std::println("lines {}\nwrong {}\ntotal {}", lines, wrong, total);
}
