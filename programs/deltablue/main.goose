// DeltaBlue: an incremental constraint solver, on a chain of N variables and on
// N scaled pairs of variables.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/deltablue.h and
// deltablue.cpp (Mario Wolczko's terms, see AWFY's LICENSE.md), changed to take
// its size as an argument and to print the marks each test used. Variables and
// constraints live in arrays and name each other by index, since the solver
// recurses and Goose keeps no reference stored inside a recursion. A
// variable's constraints are a run of a slice pool that grows as AWFY's Vector
// does, a strength is its number, without the dictionaries that look it up by
// name, and a constraint's kind is an enum its functions match on.
import std;
import os;
import slice_pool;

// Strengths, strongest first: a smaller number is stronger.
let REQUIRED = -800;
let PREFERRED = -400;
let STRONG_DEFAULT = -200;
let DEFAULT = 0;
let ABSOLUTE_WEAKEST = 10000;

fn stronger(s: i64, t: i64) -> bool { s < t }
fn weaker(s: i64, t: i64) -> bool { s > t }
fn weakest(s: i64, t: i64) -> i64 { if weaker(t, s) { t } else { s } }

let FORWARD = 0;
let BACKWARD = 1;
let NONE = 2;

// No constraint, where one is named by index.
let NOBODY = -1;

struct Variable {
    value: i64,
    // The constraints on it: the first `count` of a run of the planner's pool.
    constraints: i64[:],
    count: i64,
    determined_by: i64,
    mark: i64,
    walk_strength: i64,
    stay: bool,
}

// The variables a constraint joins.
enum Kind {
    Edit { output: i64 },
    Stay { output: i64 },
    Equality { v1: i64, v2: i64 },
    Scale { v1: i64, v2: i64, scale: i64, offset: i64 },
}

// An edit or stay constraint is satisfied or not, and an equality or scale
// constraint runs one way or none.
struct Constraint { strength: i64, satisfied: bool, direction: i64, kind: Kind }

struct Planner {
    current_mark: i64,
    variables: Variable[>..]&,
    constraints: Constraint[>..]&,
    runs: slice_pool<i64>&,
    // The constraints each removal left unsatisfied, above those of the
    // removals it is inside.
    unsatisfied: i64[>..<]&,
}

// AWFY's own sort, a quicksort on the median of three.
recursive fn sort_range<T, C>(v: T[:], i: i64, j: i64) {
    let n = j + 1 - i;
    if n <= 1 { return; }
    var di = v[i];
    var dj = v[j];
    if C(di, dj) > 0 {
        swap(v[i], v[j]);
        swap(di, dj);
    }
    if n > 2 {
        let ij = (i + j) / 2;
        var dij = v[ij];
        if C(di, dij) <= 0 {
            if C(dij, dj) > 0 {
                swap(v[j], v[ij]);
                dij = dj;
            }
        } else {
            swap(v[i], v[ij]);
            dij = di;
        }
        if n > 3 {
            var k = i;
            var l = j - 1;
            loop {
                while k <= l && C(dij, v[l]) <= 0 { l -= 1; }
                k += 1;
                while k <= l && C(v[k], dij) <= 0 { k += 1; }
                if k > l { break; }
                swap(v[k], v[l]);
            }
            sort_range(v, i, l, C);
            sort_range(v, k, j, C);
        }
    }
}

fn variable(p: Planner&, value: i64) -> i64 {
    p.variables.push(Variable {
        value: value, constraints: p.runs.alloc_slice(2), count: 0, determined_by: NOBODY,
        mark: 0, walk_strength: ABSOLUTE_WEAKEST, stay: true,
    });
    return p.variables.len - 1;
}

fn add_constraint(p: Planner&, variable: i64, c: i64) {
    let v .= p.variables[variable];
    if v.count == v.constraints.len {
        v.constraints = p.runs.realloc_slice(v.constraints, 2 * v.count);
    }
    v.constraints[v.count] = c;
    v.count += 1;
}

fn remove_constraint(p: Planner&, variable: i64, c: i64) {
    let v .= p.variables[variable];
    var kept = 0;
    for i in v.count {
        if v.constraints[i] != c {
            v.constraints[kept] = v.constraints[i];
            kept += 1;
        }
    }
    v.count = kept;
    if v.determined_by == c { v.determined_by = NOBODY; }
}

fn is_input(p: Planner&, c: i64) -> bool {
    match p.constraints[c].kind { Edit e => true, _ => false }
}

fn is_satisfied(p: Planner&, c: i64) -> bool {
    let d = p.constraints[c];
    match d.kind {
        Edit, Stay => d.satisfied,
        _ => d.direction != NONE,
    }
}

fn mark_unsatisfied(p: Planner&, c: i64) {
    let d .= p.constraints[c];
    d.satisfied = false;
    d.direction = NONE;
}

fn add_to_graph(p: Planner&, c: i64) {
    match p.constraints[c].kind {
        Edit e => { add_constraint(p, e.output, c); },
        Stay s => { add_constraint(p, s.output, c); },
        Equality e => { add_constraint(p, e.v1, c); add_constraint(p, e.v2, c); },
        Scale s => {
            add_constraint(p, s.v1, c);
            add_constraint(p, s.v2, c);
            add_constraint(p, s.scale, c);
            add_constraint(p, s.offset, c);
        },
    }
    mark_unsatisfied(p, c);
}

fn remove_from_graph(p: Planner&, c: i64) {
    match p.constraints[c].kind {
        Edit e => { remove_constraint(p, e.output, c); },
        Stay s => { remove_constraint(p, s.output, c); },
        Equality e => { remove_constraint(p, e.v1, c); remove_constraint(p, e.v2, c); },
        Scale s => {
            remove_constraint(p, s.v1, c);
            remove_constraint(p, s.v2, c);
            remove_constraint(p, s.scale, c);
            remove_constraint(p, s.offset, c);
        },
    }
    mark_unsatisfied(p, c);
}

// Which way a constraint between `v1` and `v2` can run, if any.
fn direction(strength: i64, v1: Variable&, v2: Variable&, mark: i64) -> i64 {
    if v1.mark == mark {
        return if v2.mark != mark && stronger(strength, v2.walk_strength) { FORWARD } else { NONE };
    }
    if v2.mark == mark {
        return if v1.mark != mark && stronger(strength, v1.walk_strength) { BACKWARD } else { NONE };
    }
    if weaker(v1.walk_strength, v2.walk_strength) {
        return if stronger(strength, v1.walk_strength) { BACKWARD } else { NONE };
    }
    return if stronger(strength, v2.walk_strength) { FORWARD } else { NONE };
}

fn choose_method(p: Planner&, c: i64, mark: i64) {
    let d .= p.constraints[c];
    match d.kind {
        Edit e => {
            let out .= p.variables[e.output];
            d.satisfied = out.mark != mark && stronger(d.strength, out.walk_strength);
        },
        Stay s => {
            let out .= p.variables[s.output];
            d.satisfied = out.mark != mark && stronger(d.strength, out.walk_strength);
        },
        Equality e => { d.direction = direction(d.strength, p.variables[e.v1], p.variables[e.v2], mark); },
        Scale s => { d.direction = direction(d.strength, p.variables[s.v1], p.variables[s.v2], mark); },
    }
}

fn execute(p: Planner&, c: i64) {
    let d = p.constraints[c];
    match d.kind {
        Edit, Stay => {},
        Equality e => {
            let v1 .= p.variables[e.v1];
            let v2 .= p.variables[e.v2];
            if d.direction == FORWARD { v2.value = v1.value; } else { v1.value = v2.value; }
        },
        Scale s => {
            let v1 .= p.variables[s.v1];
            let v2 .= p.variables[s.v2];
            let scale = p.variables[s.scale].value;
            let offset = p.variables[s.offset].value;
            if d.direction == FORWARD { v2.value = v1.value * scale + offset; }
            else { v1.value = (v2.value - offset) / scale; }
        },
    }
}

fn mark_inputs(p: Planner&, c: i64, mark: i64) {
    let d = p.constraints[c];
    match d.kind {
        Edit, Stay => {},
        Equality e => { p.variables[if d.direction == FORWARD { e.v1 } else { e.v2 }].mark = mark; },
        Scale s => {
            p.variables[if d.direction == FORWARD { s.v1 } else { s.v2 }].mark = mark;
            p.variables[s.scale].mark = mark;
            p.variables[s.offset].mark = mark;
        },
    }
}

// A constraint's output, and a binary one's input, as variables.
fn get_output(p: Planner&, c: i64) -> i64 {
    let d = p.constraints[c];
    match d.kind {
        Edit e => e.output,
        Stay s => s.output,
        Equality e => if d.direction == FORWARD { e.v2 } else { e.v1 },
        Scale s => if d.direction == FORWARD { s.v2 } else { s.v1 },
    }
}

fn get_input(p: Planner&, c: i64) -> i64 {
    let d = p.constraints[c];
    match d.kind {
        Edit e => e.output,
        Stay s => s.output,
        Equality e => if d.direction == FORWARD { e.v1 } else { e.v2 },
        Scale s => if d.direction == FORWARD { s.v1 } else { s.v2 },
    }
}

// Whether every input is known: AWFY's scale constraint asks only of its end,
// as a binary constraint does, not of its scale and offset.
fn inputs_known(p: Planner&, c: i64, mark: i64) -> bool {
    match p.constraints[c].kind {
        Edit, Stay => true,
        _ => {
            let v .= p.variables[get_input(p, c)];
            v.mark == mark || v.stay || v.determined_by == NOBODY
        },
    }
}

fn recalculate(p: Planner&, c: i64) {
    let d = p.constraints[c];
    let out .= p.variables[get_output(p, c)];
    match d.kind {
        Edit, Stay => {
            out.walk_strength = d.strength;
            out.stay = !is_input(p, c);
        },
        Equality e => {
            let input .= p.variables[get_input(p, c)];
            out.walk_strength = weakest(d.strength, input.walk_strength);
            out.stay = input.stay;
        },
        Scale s => {
            let input .= p.variables[get_input(p, c)];
            out.walk_strength = weakest(d.strength, input.walk_strength);
            out.stay = input.stay && p.variables[s.scale].stay && p.variables[s.offset].stay;
        },
    }
    if out.stay { execute(p, c); }
}

fn new_mark(p: Planner&) -> i64 {
    p.current_mark += 1;
    return p.current_mark;
}

fn add_constraints_consuming_to(p: Planner&, variable: i64, coll: i64[>..]&) {
    let v = p.variables[variable];
    for c in v.constraints[..v.count] {
        if c != v.determined_by && is_satisfied(p, c) { coll.push(c); }
    }
}

// Pushes the constraints left unsatisfied onto the planner's stack.
fn remove_propagate_from(p: Planner&, out: i64) {
    let o .= p.variables[out];
    o.determined_by = NOBODY;
    o.walk_strength = ABSOLUTE_WEAKEST;
    o.stay = true;
    var todo: i64[>..] = [out];
    var at = 0;
    while at < todo.len {
        let v = p.variables[todo[at]];
        at += 1;
        for c in v.constraints[..v.count] {
            if !is_satisfied(p, c) { p.unsatisfied.push(c); }
        }
        for c in v.constraints[..v.count] {
            if c != v.determined_by && is_satisfied(p, c) {
                recalculate(p, c);
                todo.push(get_output(p, c));
            }
        }
    }
}

fn incremental_remove(p: Planner&, c: i64) {
    let out = get_output(p, c);
    mark_unsatisfied(p, c);
    remove_from_graph(p, c);
    let mark = p.unsatisfied.len;
    remove_propagate_from(p, out);
    let end = p.unsatisfied.len;
    sort_range(p.unsatisfied[mark..end], 0, end - mark - 1) { a, b =>
        if stronger(p.constraints[a].strength, p.constraints[b].strength) { -1 } else { 1 }
    };
    for i in mark..end { incremental_add(p, p.unsatisfied[i]); }
    p.unsatisfied.resize(mark);
}

fn add_propagate(p: Planner&, c: i64, mark: i64) -> bool {
    var cycle = false;
    {
        var todo: i64[>..] = [c];
        var at = 0;
        while at < todo.len && !cycle {
            let d = todo[at];
            at += 1;
            if p.variables[get_output(p, d)].mark == mark { cycle = true; }
            else {
                recalculate(p, d);
                add_constraints_consuming_to(p, get_output(p, d), todo);
            }
        }
    }
    if cycle {
        incremental_remove(p, c);
        return false;
    }
    return true;
}

fn satisfy(p: Planner&, c: i64, mark: i64) -> i64 {
    var overridden = NOBODY;
    choose_method(p, c, mark);
    if is_satisfied(p, c) {
        mark_inputs(p, c, mark);
        let out = get_output(p, c);
        overridden = p.variables[out].determined_by;
        if overridden != NOBODY { mark_unsatisfied(p, overridden); }
        p.variables[out].determined_by = c;
        guard add_propagate(p, c, mark) else { write_stderr("Cycle encountered\n"); exit(1); }
        p.variables[out].mark = mark;
    } else if p.constraints[c].strength == REQUIRED {
        write_stderr("Could not satisfy a required constraint\n");
        exit(1);
    }
    return overridden;
}

recursive fn incremental_add(p: Planner&, c: i64) {
    let mark = new_mark(p);
    var overridden = satisfy(p, c, mark);
    while overridden != NOBODY { overridden = satisfy(p, overridden, mark); }
}

fn constraint(p: Planner&, strength: i64, kind: Kind) -> i64 {
    p.constraints.push(Constraint { strength: strength, satisfied: false, direction: NONE, kind: kind });
    let c = p.constraints.len - 1;
    add_to_graph(p, c);
    incremental_add(p, c);
    return c;
}

fn destroy_constraint(p: Planner&, c: i64) {
    if is_satisfied(p, c) { incremental_remove(p, c); }
    remove_from_graph(p, c);
}

// The plan for the edit constraint `c`: AWFY's extractPlanFromConstraints
// on a vector of the one constraint.
fn make_plan(p: Planner&, c: i64) -> i64[>..] {
    var todo: i64[>..] = [];
    if is_input(p, c) && is_satisfied(p, c) { todo.push(c); }
    let mark = new_mark(p);
    var plan: i64[>..] = [];
    var at = 0;
    while at < todo.len {
        let d = todo[at];
        at += 1;
        let out = get_output(p, d);
        if p.variables[out].mark != mark && inputs_known(p, d, mark) {
            plan.push(d);
            p.variables[out].mark = mark;
            add_constraints_consuming_to(p, out, todo);
        }
    }
    return plan;
}

fn execute_plan(p: Planner&, plan: i64[:]) {
    for c in plan { execute(p, c); }
}

fn change(p: Planner&, v: i64, new_value: i64) {
    let edit = constraint(p, PREFERRED, Kind.Edit { output: v });
    let plan = make_plan(p, edit);
    for i in 10 {
        p.variables[v].value = new_value;
        execute_plan(p, plan);
    }
    destroy_constraint(p, edit);
}

fn fail(message: const u8[:]) {
    write_stderr(str(message, "\n"));
    exit(1);
}

// Returns the marks the planner used.
fn chain_test(n: i64) -> i64 {
    var variables: Variable[>..] = [];
    var constraints: Constraint[>..] = [];
    var runs = slice_pool<i64> {};
    var unsatisfied: i64[>..<] = [];
    var p = Planner { current_mark: 1, variables: variables, constraints: constraints, runs: runs, unsatisfied: unsatisfied };
    // The variables are numbered from 0, in the order they are made.
    for i in n + 1 { variable(p, 0); }
    for i in n { constraint(p, REQUIRED, Kind.Equality { v1: i, v2: i + 1 }); }
    constraint(p, STRONG_DEFAULT, Kind.Stay { output: n });

    let edit = constraint(p, PREFERRED, Kind.Edit { output: 0 });
    let plan = make_plan(p, edit);
    for i in 100 {
        p.variables[0].value = i;
        execute_plan(p, plan);
        if p.variables[n].value != i { fail("Chain test failed!"); }
    }
    destroy_constraint(p, edit);
    return p.current_mark;
}

fn projection_test(n: i64) -> i64 {
    var variables: Variable[>..] = [];
    var constraints: Constraint[>..] = [];
    var runs = slice_pool<i64> {};
    var unsatisfied: i64[>..<] = [];
    var p = Planner { current_mark: 1, variables: variables, constraints: constraints, runs: runs, unsatisfied: unsatisfied };
    var dests: i64[>..] = [];
    let scale = variable(p, 10);
    let offset = variable(p, 1000);
    var src = NOBODY;
    var dst = NOBODY;
    for i in 1..n + 1 {
        src = variable(p, i);
        dst = variable(p, i);
        dests.push(dst);
        constraint(p, DEFAULT, Kind.Stay { output: src });
        constraint(p, REQUIRED, Kind.Scale { v1: src, v2: dst, scale: scale, offset: offset });
    }

    change(p, src, 17);
    if p.variables[dst].value != 1170 { fail("Projection test 1 failed!"); }

    change(p, dst, 1050);
    if p.variables[src].value != 5 { fail("Projection test 2 failed!"); }

    change(p, scale, 5);
    for i in n - 1 {
        if p.variables[dests[i]].value != (i + 1) * 5 + 1000 { fail("Projection test 3 failed!"); }
    }

    change(p, offset, 2000);
    for i in n - 1 {
        if p.variables[dests[i]].value != (i + 1) * 5 + 2000 { fail("Projection test 4 failed!"); }
    }
    return p.current_mark;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: deltablue N"); }
    let chain = chain_test(n);
    let projection = projection_test(n);
    print("verified");
    print("chain test marks: ", chain);
    print("projection test marks: ", projection);
}
