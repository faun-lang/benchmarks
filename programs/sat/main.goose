// SAT: decide random 3-SAT instances by DPLL with two watched literals.
import std;
import os;

// 4.26 clauses a variable, where random 3-SAT is hardest.
let VARIABLES = 60;
let CLAUSES = 256;

// A literal is twice its variable, plus one if negated. A clause watches its
// first two. No literal is watched by more than every clause, so each
// literal's watches are a limited array.
struct Solver {
    clauses: i64[3][CLAUSES],
    watches: i64[..CLAUSES][2 * VARIABLES],
    value: i64[VARIABLES],  // 1 true, -1 false, 0 not yet
    trail: i64[..VARIABLES],
    propagated: i64,
    decisions: i64,
}

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn truth(s: Solver&, literal: i64) -> i64 {
    if literal & 1 == 1 { return -s.value[literal >> 1]; }
    return s.value[literal >> 1];
}

fn assign(s: Solver&, literal: i64) {
    s.value[literal >> 1] = 1 - 2 * (literal & 1);
    s.trail.push(literal);
}

// Whether the trail's literals imply others without making a clause false.
fn propagate(s: Solver&) -> bool {
    while s.propagated < s.trail.len {
        let falsified = s.trail[s.propagated] ^ 1;
        s.propagated++;
        var kept = 0;
        var i = 0;
        while i < s.watches[falsified].len {
            let c = s.watches[falsified][i];
            if s.clauses[c][0] == falsified {
                s.clauses[c][0] = s.clauses[c][1];
                s.clauses[c][1] = falsified;
            }
            let first = s.clauses[c][0];
            let third = s.clauses[c][2];
            if truth(s, first) > 0 {
                s.watches[falsified][kept] = c;
                kept++;
            } else if truth(s, third) >= 0 {
                s.clauses[c][1] = third;
                s.clauses[c][2] = falsified;
                s.watches[third].push(c);
            } else if truth(s, first) == 0 {
                s.watches[falsified][kept] = c;
                kept++;
                assign(s, first);
            } else {
                while i < s.watches[falsified].len {
                    s.watches[falsified][kept] = s.watches[falsified][i];
                    kept++;
                    i++;
                }
                s.watches[falsified].resize(kept, 0);
                return false;
            }
            i++;
        }
        s.watches[falsified].resize(kept, 0);
    }
    return true;
}

recursive fn solve(s: Solver&) -> bool {
    if !propagate(s) { return false; }
    var v = 0;
    while v < VARIABLES && s.value[v] != 0 { v++; }
    if v == VARIABLES { return true; }
    s.decisions++;
    let mark = s.trail.len;
    for negated in 2 {
        assign(s, 2 * v + negated);
        if solve(s) { return true; }
        while s.trail.len > mark { s.value[s.trail.pop() >> 1] = 0; }
        s.propagated = mark;
    }
    return false;
}

fn repeats(literals: i64[:], variable: i64) -> bool {
    for literal in literals {
        if literal >> 1 == variable { return true; }
    }
    return false;
}

fn generate(s: Solver&, state: u64&) {
    for c in CLAUSES {
        for k in 3 {
            var r = next_random(state);
            while repeats(s.clauses[c][..k], (r % VARIABLES) as i64) { r = next_random(state); }
            s.clauses[c][k] = (r % VARIABLES * 2 + (r >> 63)) as i64;
        }
        s.watches[s.clauses[c][0]].push(c);
        s.watches[s.clauses[c][1]].push(c);
    }
}

fn main() {
    let instances, ok = parse_int(args()[1]);
    guard ok else { abort("usage: sat INSTANCES"); }
    var state: u64 = 0;
    var satisfiable = 0;
    var decisions = 0;
    for instance in instances {
        var s = Solver { .. };
        generate(s, state);
        if solve(s) { satisfiable++; }
        decisions += s.decisions;
    }
    print(satisfiable, " ", instances - satisfiable, " ", decisions);
}
