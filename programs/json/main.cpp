// Json: parse a JSON document again and again into a tree of values.
#include <charconv>
#include <cstddef>
#include <format>
#include <iostream>
#include <iterator>
#include <print>
#include <stdexcept>
#include <string>
#include <string_view>
#include <variant>
#include <vector>

struct Value;
struct Member;
using Array = std::vector<Value>;
using Object = std::vector<Member>;

struct Value {
    std::variant<std::nullptr_t, bool, long, std::string, Array, Object> data;
};

struct Member {
    std::string name;
    Value value;
};

class Parser {
    std::string_view text;
    std::size_t at = 0;

    [[noreturn]] static void fail() { throw std::runtime_error("malformed JSON"); }

    bool accept(char byte) {
        if (peek() != byte) return false;
        at++;
        return true;
    }

    void expect(char byte) {
        if (!accept(byte)) fail();
    }

    void literal(std::string_view word) {
        if (!text.substr(at).starts_with(word)) fail();
        at += word.size();
    }

    std::string string() {
        expect('"');
        std::size_t end = text.find('"', at);
        if (end == std::string_view::npos) fail();
        std::string copy(text.substr(at, end - at));
        at = end + 1;
        return copy;
    }

public:
    explicit Parser(std::string_view text) : text(text) {}

    // The next byte that is not a space, 0 at the end.
    char peek() {
        while (at < text.size() && (text[at] == ' ' || text[at] == '\n' || text[at] == '\r' || text[at] == '\t'))
            at++;
        return at < text.size() ? text[at] : 0;
    }

    Value value() {
        switch (peek()) {
        case 'n': literal("null"); return {nullptr};
        case 't': literal("true"); return {true};
        case 'f': literal("false"); return {false};
        case '"': return {string()};
        case '[': {
            at++;
            Array items;
            if (peek() != ']') {
                do items.push_back(value());
                while (accept(','));
            }
            expect(']');
            return {std::move(items)};
        }
        case '{': {
            at++;
            Object members;
            if (peek() != '}') {
                do {
                    std::string name = string();
                    expect(':');
                    members.push_back({std::move(name), value()});
                } while (accept(','));
            }
            expect('}');
            return {std::move(members)};
        }
        default: {
            long number;
            auto [end, error] = std::from_chars(text.data() + at, text.data() + text.size(), number);
            if (error != std::errc()) fail();
            at = end - text.data();
            return {number};
        }
        }
    }
};

struct Totals {
    long values = 0, bytes = 0, sum = 0;

    // Count a value and everything in it: the bytes of each string and name, and each number.
    void add(const Value& value) {
        values++;
        if (auto number = std::get_if<long>(&value.data)) {
            sum += *number;
        } else if (auto string = std::get_if<std::string>(&value.data)) {
            bytes += string->size();
        } else if (auto items = std::get_if<Array>(&value.data)) {
            for (const Value& item : *items) add(item);
        } else if (auto members = std::get_if<Object>(&value.data)) {
            for (const Member& member : *members) {
                bytes += member.name.size();
                add(member.value);
            }
        }
    }
};

int main(int argc, char** argv) {
    long runs = argc > 1 ? std::stol(argv[1]) : 1;
    std::ios::sync_with_stdio(false);
    std::string document(std::istreambuf_iterator<char>(std::cin), {});
    Totals totals;
    for (long run = 0; run < runs; run++) {
        std::string text = std::format("[{},{}]", run, document);
        Parser parser(text);
        Value value = parser.value();
        if (parser.peek() != 0) throw std::runtime_error("malformed JSON");
        totals.add(value);
    }
    std::println("{} {} {}", totals.values, totals.bytes, totals.sum);
}
