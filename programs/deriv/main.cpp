// Deriv: differentiate x^x again and again, simplifying as it goes.
#include <cstdint>
#include <memory>
#include <print>
#include <string>

enum class Kind { num, x, add, mul, pow, ln };

// Expressions share their parts.
struct Expr;
using E = std::shared_ptr<const Expr>;

struct Expr {
    Kind kind;
    std::int64_t value = 0;
    E left, right;
};

E make(Kind kind, const E& left = nullptr, const E& right = nullptr) {
    return std::make_shared<const Expr>(kind, 0, left, right);
}

E num(std::int64_t n) { return std::make_shared<const Expr>(Kind::num, n); }

bool is_num(const E& e) { return e->kind == Kind::num; }

bool is_num(const E& e, std::int64_t n) { return is_num(e) && e->value == n; }

E add(const E& f, const E& g) {
    if (is_num(f) && is_num(g)) return num(f->value + g->value);
    if (is_num(f, 0)) return g;
    if (is_num(g, 0)) return f;
    if (is_num(g)) return add(g, f);
    if (g->kind == Kind::add && is_num(g->left)) {
        if (is_num(f)) return add(num(f->value + g->left->value), g->right);
        return add(g->left, add(f, g->right));
    }
    if (f->kind == Kind::add) return add(f->left, add(f->right, g));
    return make(Kind::add, f, g);
}

E mul(const E& f, const E& g) {
    if (is_num(f) && is_num(g)) return num(f->value * g->value);
    if (is_num(f, 0) || is_num(g, 0)) return num(0);
    if (is_num(f, 1)) return g;
    if (is_num(g, 1)) return f;
    if (is_num(g)) return mul(g, f);
    if (g->kind == Kind::mul && is_num(g->left)) {
        if (is_num(f)) return mul(num(f->value * g->left->value), g->right);
        return mul(g->left, mul(f, g->right));
    }
    if (f->kind == Kind::mul) return mul(f->left, mul(f->right, g));
    return make(Kind::mul, f, g);
}

E power(const E& f, const E& g) {
    if (is_num(g, 0)) return num(1);
    if (is_num(g, 1)) return f;
    return make(Kind::pow, f, g);
}

E derivative(const E& e) {
    const E &f = e->left, &g = e->right;
    switch (e->kind) {
    case Kind::num: return num(0);
    case Kind::x: return num(1);
    case Kind::add: return add(derivative(f), derivative(g));
    case Kind::mul: return add(mul(f, derivative(g)), mul(g, derivative(f)));
    case Kind::pow:
        return mul(e, add(mul(mul(g, derivative(f)), power(f, num(-1))), mul(make(Kind::ln, f), derivative(g))));
    case Kind::ln: return mul(derivative(f), power(f, num(-1)));
    }
    return nullptr;
}

std::uint64_t leaves(const Expr& e) {
    switch (e.kind) {
    case Kind::num:
    case Kind::x: return 1;
    case Kind::ln: return leaves(*e.left);
    default: return leaves(*e.left) + leaves(*e.right);
    }
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::stoi(argv[1]) : 5;
    E x = make(Kind::x);
    E e = power(x, x);
    for (int i = 0; i < n; i++) {
        e = derivative(e);
        std::println("{}", leaves(*e));
    }
}
