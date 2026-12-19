// The expression problem: three kinds of expression, three operations on them.
#include <cstdint>
#include <cstdlib>
#include <memory>
#include <print>
#include <variant>

struct Expr;
using Ptr = std::unique_ptr<Expr>;

struct Number {
    std::uint64_t value;
};
struct Add {
    Ptr a, b;
};
struct Multiply {
    Ptr a, b;
};

struct Expr : std::variant<Number, Add, Multiply> {
    using variant::variant;
};

template <class... F> struct overloaded : F... {
    using F::operator()...;
};

std::size_t count(const Expr& expr) {
    return std::visit(overloaded{
                          [](const Number&) -> std::size_t { return 1; },
                          [](const auto& e) { return 1 + count(*e.a) + count(*e.b); },
                      },
                      expr);
}

std::uint64_t evaluate(const Expr& expr) {
    return std::visit(overloaded{
                          [](const Number& n) { return n.value; },
                          [](const Add& e) { return evaluate(*e.a) + evaluate(*e.b); },
                          [](const Multiply& e) { return evaluate(*e.a) * evaluate(*e.b); },
                      },
                      expr);
}

bool is(const Ptr& expr, std::uint64_t value) {
    auto number = std::get_if<Number>(expr.get());
    return number && number->value == value;
}

Ptr simplify(const Expr& expr) {
    return std::visit(overloaded{
                          [](const Number& n) { return std::make_unique<Expr>(n); },
                          [](const Add& e) {
                              Ptr a = simplify(*e.a), b = simplify(*e.b);
                              if (is(a, 0)) return b;
                              if (is(b, 0)) return a;
                              return std::make_unique<Expr>(Add{std::move(a), std::move(b)});
                          },
                          [](const Multiply& e) {
                              Ptr a = simplify(*e.a), b = simplify(*e.b);
                              if (is(a, 0) || is(b, 1)) return a;
                              if (is(b, 0) || is(a, 1)) return b;
                              return std::make_unique<Expr>(Multiply{std::move(a), std::move(b)});
                          },
                      },
                      expr);
}

std::uint64_t next(std::uint64_t seed) {
    return seed * 6364136223846793005u + 1442695040888963407u;
}

Ptr build(int depth, std::uint64_t seed) {
    if (depth == 0) return std::make_unique<Expr>(Number{(seed >> 33) % 4});
    Ptr a = build(depth - 1, next(seed)), b = build(depth - 1, next(seed + 1));
    if ((seed >> 40) % 2 == 0) return std::make_unique<Expr>(Add{std::move(a), std::move(b)});
    return std::make_unique<Expr>(Multiply{std::move(a), std::move(b)});
}

int main(int argc, char** argv) {
    Ptr expr = build(argc > 1 ? std::atoi(argv[1]) : 1, 1);
    Ptr simple = simplify(*expr);
    std::println("{} parts make {}", count(*expr), evaluate(*expr));
    std::println("{} parts make {}", count(*simple), evaluate(*simple));
}
