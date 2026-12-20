// DeltaBlue: solve constraints incrementally, on a chain of equalities and on scaled pairs.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <memory>
#include <print>
#include <string>
#include <vector>

// Strengths, strongest first: a smaller number is stronger.
enum Strength { required = -800, preferred = -400, strong_default = -200, normal = 0, weakest = 10000 };

enum class Kind { edit, stay, equality, scale };
enum class Direction { none, forward, backward };

struct Constraint;

struct Variable {
    std::int64_t value = 0;
    std::vector<Constraint*> constraints;
    Constraint* determined_by = nullptr;
    std::int64_t mark = 0;
    int walk_strength = weakest;
    bool stay = true;
};

[[noreturn]] void fail(const char* message) {
    std::println(stderr, "{}", message);
    std::exit(1);
}

// A constraint runs forward from `from` to `to`, backward, or not at all. An
// edit or a stay constraint has only `to`. A scale constraint keeps
// to = from * scale + offset.
struct Constraint {
    Kind kind;
    int strength;
    Direction direction = Direction::none;
    Variable *from = nullptr, *to = nullptr, *scale = nullptr, *offset = nullptr;

    Variable* input() const { return direction == Direction::forward ? from : to; }
    Variable* output() const { return direction == Direction::backward ? from : to; }

    std::array<Variable*, 4> ends() const { return {from, to, scale, offset}; }

    void attach() {
        for (Variable* v : ends())
            if (v) v->constraints.push_back(this);
    }

    void detach() {
        for (Variable* v : ends()) {
            if (!v) continue;
            std::erase(v->constraints, this);
            if (v->determined_by == this) v->determined_by = nullptr;
        }
        direction = Direction::none;
    }

    // Towards the end that is not marked, or else the weaker end, if the
    // constraint is stronger than that end.
    Direction choose(std::int64_t mark) const {
        bool forward = !from || from->mark == mark
                       || (to->mark != mark && from->walk_strength <= to->walk_strength);
        Variable* out = forward ? to : from;
        if (out->mark == mark || strength >= out->walk_strength) return Direction::none;
        return forward ? Direction::forward : Direction::backward;
    }

    void execute() {
        if (kind == Kind::equality) {
            if (direction == Direction::forward) to->value = from->value;
            else from->value = to->value;
        } else if (kind == Kind::scale) {
            if (direction == Direction::forward) to->value = from->value * scale->value + offset->value;
            else from->value = (to->value - offset->value) / scale->value;
        }
    }

    // Gives the output the strength and stay its inputs give it, and works it
    // out where it stays.
    void recalculate() {
        Variable* out = output();
        if (kind == Kind::edit || kind == Kind::stay) {
            out->walk_strength = strength;
            out->stay = kind == Kind::stay;
            return;
        }
        Variable* in = input();
        out->walk_strength = std::max(in->walk_strength, strength);
        out->stay = in->stay && (kind != Kind::scale || (scale->stay && offset->stay));
        if (out->stay) execute();
    }

    void mark_inputs(std::int64_t mark) {
        if (from) input()->mark = mark;
        if (scale) scale->mark = mark;
        if (offset) offset->mark = mark;
    }
};

using Plan = std::vector<Constraint*>;

// The satisfied constraints on `v`, but for the one that determines it.
void push_consumers(std::vector<Constraint*>& todo, const Variable& v) {
    for (Constraint* c : v.constraints)
        if (c != v.determined_by && c->direction != Direction::none) todo.push_back(c);
}

Constraint* pop(std::vector<Constraint*>& todo) {
    Constraint* c = todo.back();
    todo.pop_back();
    return c;
}

void run(const Plan& plan) {
    for (Constraint* c : plan) c->execute();
}

// Owns the constraints it is given, and counts the marks it uses.
class Planner {
    std::vector<std::unique_ptr<Constraint>> made;

public:
    std::int64_t marks = 1;

    Constraint* constrain(Kind kind, int strength, Variable* to, Variable* from = nullptr,
                          Variable* scale = nullptr, Variable* offset = nullptr) {
        auto& c = made.emplace_back(std::make_unique<Constraint>(
            Constraint{.kind = kind, .strength = strength, .from = from, .to = to, .scale = scale, .offset = offset}));
        c->attach();
        add(c.get());
        return c.get();
    }

    void destroy(Constraint* c) {
        if (c->direction != Direction::none) remove(c);
        else c->detach();
    }

    // The constraints to run, in order, when the variable `edit` holds changes.
    Plan make_plan(Constraint* edit) {
        std::int64_t mark = ++marks;
        Plan plan;
        std::vector<Constraint*> todo{edit};
        while (!todo.empty()) {
            Constraint* c = pop(todo);
            Variable *out = c->output(), *in = c->from ? c->input() : nullptr;
            if (out->mark != mark && (!in || in->mark == mark || in->stay || !in->determined_by)) {
                plan.push_back(c);
                out->mark = mark;
                push_consumers(todo, *out);
            }
        }
        return plan;
    }

    // Sets `v` to `value` ten times through an edit constraint, and lets it go.
    void change(Variable& v, std::int64_t value) {
        Constraint* c = constrain(Kind::edit, preferred, &v);
        Plan plan = make_plan(c);
        for (int i = 0; i < 10; i++) {
            v.value = value;
            run(plan);
        }
        destroy(c);
    }

private:
    // Works out the strengths downstream of `c`, which was just satisfied.
    void propagate(Constraint* c, std::int64_t mark) {
        std::vector<Constraint*> todo{c};
        while (!todo.empty()) {
            Constraint* d = pop(todo);
            if (d->output()->mark == mark) fail("a cycle of constraints");
            d->recalculate();
            push_consumers(todo, *d->output());
        }
    }

    // Satisfies `c` if it can, and returns the constraint it overrode.
    Constraint* satisfy(Constraint* c, std::int64_t mark) {
        c->direction = c->choose(mark);
        if (c->direction == Direction::none) {
            if (c->strength == required) fail("a required constraint left unsatisfied");
            return nullptr;
        }
        c->mark_inputs(mark);
        Variable* out = c->output();
        Constraint* overridden = out->determined_by;
        if (overridden) overridden->direction = Direction::none;
        out->determined_by = c;
        propagate(c, mark);
        out->mark = mark;
        return overridden;
    }

    void add(Constraint* c) {
        std::int64_t mark = ++marks;
        Constraint* overridden = satisfy(c, mark);
        while (overridden) overridden = satisfy(overridden, mark);
    }

    // Takes `c` away, works out the strengths downstream of its output again,
    // and adds back what that left unsatisfied, strongest first.
    void remove(Constraint* c) {
        Variable* v = c->output();
        c->detach();
        v->determined_by = nullptr;
        v->walk_strength = weakest;
        v->stay = true;
        std::vector<Constraint*> todo, unsatisfied;
        while (true) {
            for (Constraint* d : v->constraints) {
                if (d->direction == Direction::none) {
                    unsatisfied.push_back(d);
                } else if (d != v->determined_by) {
                    d->recalculate();
                    todo.push_back(d);
                }
            }
            if (todo.empty()) break;
            v = pop(todo)->output();
        }
        std::ranges::stable_sort(unsatisfied, {}, &Constraint::strength);
        for (Constraint* d : unsatisfied) add(d);
    }
};

// A chain of `n` equalities held at its end, its start edited 100 times.
void chain(std::size_t n) {
    Planner planner;
    std::vector<Variable> v(n + 1);
    for (std::size_t i = 0; i < n; i++) planner.constrain(Kind::equality, required, &v[i + 1], &v[i]);
    planner.constrain(Kind::stay, strong_default, &v[n]);
    Constraint* c = planner.constrain(Kind::edit, preferred, &v[0]);
    Plan plan = planner.make_plan(c);
    for (std::int64_t i = 0; i < 100; i++) {
        v[0].value = i;
        run(plan);
    }
    planner.destroy(c);
    std::println("chain: {} marks, end value {}", planner.marks, v[n].value);
}

// `n` pairs, each the other scaled by a shared scale and offset, which change.
// Variable 0 is the scale, 1 the offset, and pair i is 2 + 2i and 3 + 2i.
void projection(std::size_t n) {
    Planner planner;
    std::vector<Variable> v(2 + 2 * n);
    Variable &scale = v[0], &offset = v[1];
    scale.value = 10;
    offset.value = 1000;
    for (std::size_t i = 0; i < n; i++) {
        Variable &from = v[2 + 2 * i], &to = v[3 + 2 * i];
        from.value = to.value = static_cast<std::int64_t>(i) + 1;
        planner.constrain(Kind::stay, normal, &from);
        planner.constrain(Kind::scale, required, &to, &from, &scale, &offset);
    }
    auto sum_ends = [&] {
        std::int64_t sum = 0;
        for (std::size_t i = 0; i < n; i++) sum += v[3 + 2 * i].value;
        return sum;
    };
    Variable &from = v[2 * n], &to = v[2 * n + 1];
    planner.change(from, 17);
    std::int64_t first = to.value;
    planner.change(to, 1050);
    std::int64_t second = from.value;
    planner.change(scale, 5);
    std::int64_t third = sum_ends();
    planner.change(offset, 2000);
    std::println("projection: {} marks, values {} {} {} {}", planner.marks, first, second, third, sum_ends());
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 100;
    chain(n);
    projection(n);
}
