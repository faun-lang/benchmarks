// The expression problem: three kinds of expression, three operations on them.
#include <cstdint>
#include <cstdlib>
#include <memory>
#include <print>
#include <variant>

struct Expr;
using Ptr = std::unique_ptr<Expr>;

struct Number {
    std::uint64_t n;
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
                          [](const auto& pair) { return 1 + count(*pair.a) + count(*pair.b); },
                      },
                      expr);
}

std::uint64_t evaluate(const Expr& expr) {
    return std::visit(overloaded{
                          [](const Number& number) { return number.n; },
                          [](const Add& add) { return evaluate(*add.a) + evaluate(*add.b); },
                          [](const Multiply& mul) { return evaluate(*mul.a) * evaluate(*mul.b); },
                      },
                      expr);
}

bool is(const Ptr& expr, std::uint64_t n) {
    auto number = std::get_if<Number>(expr.get());
    return number && number->n == n;
}

Ptr simplify(const Expr& expr) {
    return std::visit(overloaded{
                          [](const Number& number) { return std::make_unique<Expr>(number); },
                          [](const Add& add) {
                              Ptr a = simplify(*add.a), b = simplify(*add.b);
                              if (is(a, 0)) return b;
                              if (is(b, 0)) return a;
                              return std::make_unique<Expr>(Add{std::move(a), std::move(b)});
                          },
                          [](const Multiply& mul) {
                              Ptr a = simplify(*mul.a), b = simplify(*mul.b);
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

// An expression `depth` deep, its shape and numbers picked by `seed`.
Ptr build(unsigned depth, std::uint64_t seed) {
    if (depth == 0) return std::make_unique<Expr>(Number{(seed >> 33) % 4});
    Ptr left = build(depth - 1, next(seed));
    Ptr right = build(depth - 1, next(seed + 1));
    if ((seed >> 40) % 2 == 0) return std::make_unique<Expr>(Add{std::move(left), std::move(right)});
    return std::make_unique<Expr>(Multiply{std::move(left), std::move(right)});
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::println(stderr, "usage: expression-problem DEPTH");
        return 2;
    }
    Ptr expr = build(std::atoi(argv[1]), 1);
    Ptr simple = simplify(*expr);
    std::println("{} parts make {}", count(*expr), evaluate(*expr));
    std::println("{} parts make {}", count(*simple), evaluate(*simple));
}
