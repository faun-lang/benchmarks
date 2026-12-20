// SAT: decide random 3-SAT instances by DPLL with two watched literals.
#include <algorithm>
#include <array>
#include <cstdint>
#include <iterator>
#include <print>
#include <string>
#include <utility>
#include <vector>

// 4.26 clauses a variable, where random 3-SAT is hardest.
constexpr int variables = 60, clause_count = 256;

using Clause = std::array<int, 3>;

std::uint64_t next_random(std::uint64_t& state) {
    std::uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// A literal is twice its variable, plus one if negated. A clause watches its first two.
class Solver {
    std::vector<Clause> clauses;
    std::vector<std::vector<int>> watches;
    std::array<int, variables> value{};  // 1 true, -1 false, 0 not yet
    std::vector<int> trail;
    std::size_t propagated = 0;

    int truth(int literal) const { return literal & 1 ? -value[literal >> 1] : value[literal >> 1]; }

    void assign(int literal) {
        value[literal >> 1] = literal & 1 ? -1 : 1;
        trail.push_back(literal);
    }

    // Whether the trail's literals imply others without making a clause false.
    bool propagate() {
        while (propagated < trail.size()) {
            int falsified = trail[propagated++] ^ 1;
            std::vector<int>& watching = watches[falsified];
            std::size_t kept = 0;
            for (std::size_t i = 0; i < watching.size(); i++) {
                int c = watching[i];
                Clause& literals = clauses[c];
                if (literals[0] == falsified) std::swap(literals[0], literals[1]);
                if (truth(literals[0]) > 0) {
                    watching[kept++] = c;
                } else if (truth(literals[2]) >= 0) {
                    std::swap(literals[1], literals[2]);
                    watches[literals[1]].push_back(c);
                } else if (truth(literals[0]) == 0) {
                    watching[kept++] = c;
                    assign(literals[0]);
                } else {
                    while (i < watching.size()) watching[kept++] = watching[i++];
                    watching.resize(kept);
                    return false;
                }
            }
            watching.resize(kept);
        }
        return true;
    }

public:
    long decisions = 0;

    explicit Solver(std::vector<Clause> instance) : clauses(std::move(instance)), watches(2 * variables) {
        for (int c = 0; c < std::ssize(clauses); c++) {
            watches[clauses[c][0]].push_back(c);
            watches[clauses[c][1]].push_back(c);
        }
        trail.reserve(variables);
    }

    bool solve() {
        if (!propagate()) return false;
        auto unassigned = std::ranges::find(value, 0);
        if (unassigned == value.end()) return true;
        int v = unassigned - value.begin();
        decisions++;
        std::size_t mark = trail.size();
        for (int negated = 0; negated < 2; negated++) {
            assign(2 * v + negated);
            if (solve()) return true;
            for (std::size_t i = mark; i < trail.size(); i++) value[trail[i] >> 1] = 0;
            trail.resize(mark);
            propagated = mark;
        }
        return false;
    }
};

std::vector<Clause> generate(std::uint64_t& state) {
    std::vector<Clause> clauses(clause_count);
    for (Clause& literals : clauses) {
        for (int k = 0; k < 3; k++) {
            auto repeats = [&](std::uint64_t r) {
                return std::ranges::any_of(literals.begin(), literals.begin() + k,
                                           [&](int literal) { return literal >> 1 == static_cast<int>(r % variables); });
            };
            std::uint64_t r = next_random(state);
            while (repeats(r)) r = next_random(state);
            literals[k] = static_cast<int>(r % variables) * 2 + static_cast<int>(r >> 63);
        }
    }
    return clauses;
}

int main(int argc, char** argv) {
    long instances = argc > 1 ? std::stol(argv[1]) : 1;
    std::uint64_t state = 0;
    long satisfiable = 0, decisions = 0;
    for (long instance = 0; instance < instances; instance++) {
        Solver solver(generate(state));
        if (solver.solve()) satisfiable++;
        decisions += solver.decisions;
    }
    std::println("{} {} {}", satisfiable, instances - satisfiable, decisions);
}
