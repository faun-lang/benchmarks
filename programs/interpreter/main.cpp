// Interpreter: parse a small Lisp into trees, and walk them to run it.
#include <algorithm>
#include <cctype>
#include <cstddef>
#include <cstdint>
#include <iostream>
#include <iterator>
#include <print>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

enum class Kind { Number, Argument, If, Add, Subtract, Multiply, Remainder, Less, Call };

struct Expr {
    Kind kind;
    std::uint64_t number = 0;  // a number's value, or the index of an argument or function
    std::vector<Expr> parts{}; // an operator's operands, or a call's arguments
};

std::size_t find(const std::vector<std::string>& names, const std::string& name) {
    auto found = std::ranges::find(names, name);
    if (found == names.end()) throw std::runtime_error("unknown name: " + name);
    return found - names.begin();
}

class Parser {
    std::vector<std::string> tokens;
    std::size_t at = 0;
    std::vector<std::string> functions;

    const std::string& next() {
        if (at == tokens.size()) throw std::runtime_error("unexpected end");
        return tokens[at++];
    }

    void expect(const std::string& wanted) {
        if (const auto& token = next(); token != wanted) throw std::runtime_error("unexpected token: " + token);
    }

    Expr definition() {
        expect("(");
        expect("def");
        functions.push_back(next());
        expect("(");
        std::vector<std::string> parameters;
        for (std::string name; (name = next()) != ")";) parameters.push_back(name);
        Expr body = expr(parameters);
        expect(")");
        return body;
    }

    Expr expr(const std::vector<std::string>& parameters) {
        const std::string& token = next();
        if (token != "(") {
            if (std::isdigit(static_cast<unsigned char>(token[0]))) return {Kind::Number, std::stoull(token)};
            return {Kind::Argument, find(parameters, token)};
        }
        std::string head = next();
        std::vector<Expr> parts;
        while (at < tokens.size() && tokens[at] != ")") parts.push_back(expr(parameters));
        expect(")");
        Kind kind = head == "if"  ? Kind::If
                    : head == "+" ? Kind::Add
                    : head == "-" ? Kind::Subtract
                    : head == "*" ? Kind::Multiply
                    : head == "%" ? Kind::Remainder
                    : head == "<" ? Kind::Less
                                  : Kind::Call;
        if (kind == Kind::Call) return {kind, find(functions, head), std::move(parts)};
        if (parts.size() != (kind == Kind::If ? 3 : 2)) throw std::runtime_error("wrong number of operands");
        return {kind, 0, std::move(parts)};
    }

public:
    explicit Parser(const std::string& source) {
        std::string spaced;
        for (char c : source) {
            if (c == '(' || c == ')') spaced += {' ', c, ' '};
            else spaced += c;
        }
        std::istringstream words(spaced);
        tokens.assign(std::istream_iterator<std::string>(words), {});
    }

    // The bodies of every function defined, in order.
    std::vector<Expr> program() {
        std::vector<Expr> bodies;
        while (at < tokens.size()) bodies.push_back(definition());
        return bodies;
    }
};

std::uint64_t evaluate(const Expr& expr, const std::vector<std::uint64_t>& arguments, const std::vector<Expr>& bodies) {
    const auto& parts = expr.parts;
    auto operand = [&](std::size_t i) { return evaluate(parts[i], arguments, bodies); };
    switch (expr.kind) {
    case Kind::Number: return expr.number;
    case Kind::Argument: return arguments[expr.number];
    case Kind::If: return operand(0) ? operand(1) : operand(2);
    case Kind::Add: return operand(0) + operand(1);
    case Kind::Subtract: return operand(0) - operand(1);
    case Kind::Multiply: return operand(0) * operand(1);
    case Kind::Remainder: return operand(0) % operand(1);
    case Kind::Less: return operand(0) < operand(1);
    case Kind::Call: {
        std::vector<std::uint64_t> values;
        values.reserve(parts.size());
        for (const Expr& part : parts) values.push_back(evaluate(part, arguments, bodies));
        return evaluate(bodies[expr.number], values, bodies);
    }
    }
    return 0;
}

int main(int argc, char** argv) {
    std::ios::sync_with_stdio(false);
    if (argc < 2) {
        std::println(stderr, "usage: interpreter N < PROGRAM");
        return 2;
    }
    std::uint64_t n = std::stoull(argv[1]);
    std::string source(std::istreambuf_iterator<char>(std::cin), {});
    auto bodies = Parser(source).program();
    if (bodies.empty()) throw std::runtime_error("no functions");
    std::println("{}", evaluate(bodies.back(), {n}, bodies));
}
