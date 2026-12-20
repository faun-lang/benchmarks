// DeltaBlue: solve constraints incrementally, on a chain of equalities and on scaled pairs.
import std;
import os;
import slice_pool;

// Strengths, strongest first: a smaller number is stronger.
let REQUIRED = -800;
let PREFERRED = -400;
let STRONG_DEFAULT = -200;
let NORMAL = 0;
let WEAKEST = 10000;

let NONE = 0;
let FORWARD = 1;
let BACKWARD = 2;

// No constraint, where one is named by index.
let FREE = -1;

enum Kind { Edit, Stay, Equality, Scale { scale: i64, offset: i64 } }

// Runs forward from `from` to `to`, backward, or not at all. An edit or a
// stay constraint has only `to`, and `from` is the same. A scale constraint
// keeps to = from * scale + offset.
struct Constraint { kind: Kind, strength: i64, direction: i64, from: i64, to: i64 }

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

struct Planner {
    marks: i64,
    variables: Variable[>..]&,
    constraints: Constraint[>..]&,
    runs: slice_pool<i64>&,
}

fn is_unary(c: Constraint) -> bool { match c.kind { Edit, Stay => true, _ => false } }
fn input(c: Constraint) -> i64 { if c.direction == FORWARD { c.from } else { c.to } }
fn output(c: Constraint) -> i64 { if c.direction == BACKWARD { c.from } else { c.to } }

fn ends(c: Constraint) -> i64[..4] {
    return match c.kind {
        Edit, Stay => [c.to],
        Equality => [c.from, c.to],
        Scale s => [c.from, c.to, s.scale, s.offset],
    };
}

fn variable(p: Planner&, value: i64) {
    p.variables.push(Variable {
        value: value, constraints: p.runs.alloc_slice(2), count: 0, determined_by: FREE,
        mark: 0, walk_strength: WEAKEST, stay: true,
    });
}

fn attach(p: Planner&, c: i64) {
    for v in ends(p.constraints[c]) {
        let x .= p.variables[v];
        if x.count == x.constraints.len {
            x.constraints = p.runs.realloc_slice(x.constraints, 2 * x.count);
        }
        x.constraints[x.count] = c;
        x.count++;
    }
}

fn detach(p: Planner&, c: i64) {
    for v in ends(p.constraints[c]) {
        let x .= p.variables[v];
        var kept = 0;
        for i in x.count {
            if x.constraints[i] != c {
                x.constraints[kept] = x.constraints[i];
                kept++;
            }
        }
        x.count = kept;
        if x.determined_by == c { x.determined_by = FREE; }
    }
    p.constraints[c].direction = NONE;
}

// Towards the end that is not marked, or else the weaker end, if the
// constraint is stronger than that end.
fn choose(p: Planner&, c: i64, mark: i64) -> i64 {
    let d = p.constraints[c];
    let from .= p.variables[d.from];
    let to .= p.variables[d.to];
    let forward = is_unary(d) || from.mark == mark ||
                  (to.mark != mark && from.walk_strength <= to.walk_strength);
    let out .= p.variables[if forward { d.to } else { d.from }];
    if out.mark == mark || d.strength >= out.walk_strength { return NONE; }
    return if forward { FORWARD } else { BACKWARD };
}

fn execute(p: Planner&, c: i64) {
    let d = p.constraints[c];
    let from .= p.variables[d.from];
    let to .= p.variables[d.to];
    match d.kind {
        Edit, Stay => {},
        Equality => {
            if d.direction == FORWARD { to.value = from.value; } else { from.value = to.value; }
        },
        Scale s => {
            let scale = p.variables[s.scale].value;
            let offset = p.variables[s.offset].value;
            if d.direction == FORWARD { to.value = from.value * scale + offset; }
            else { from.value = (to.value - offset) / scale; }
        },
    }
}

// Gives the output the strength and stay its inputs give it, and works it out
// where it stays.
fn recalculate(p: Planner&, c: i64) {
    let d = p.constraints[c];
    let source .= p.variables[input(d)];
    let out .= p.variables[output(d)];
    match d.kind {
        Edit => { out.walk_strength = d.strength; out.stay = false; },
        Stay => { out.walk_strength = d.strength; out.stay = true; },
        Equality => {
            out.walk_strength = max(source.walk_strength, d.strength);
            out.stay = source.stay;
        },
        Scale s => {
            out.walk_strength = max(source.walk_strength, d.strength);
            out.stay = source.stay && p.variables[s.scale].stay && p.variables[s.offset].stay;
        },
    }
    if out.stay { execute(p, c); }
}

fn mark_inputs(p: Planner&, c: i64, mark: i64) {
    let d = p.constraints[c];
    match d.kind {
        Edit, Stay => {},
        Equality => { p.variables[input(d)].mark = mark; },
        Scale s => {
            p.variables[input(d)].mark = mark;
            p.variables[s.scale].mark = mark;
            p.variables[s.offset].mark = mark;
        },
    }
}

// Pushes the satisfied constraints on `v`, but for the one that determines it.
fn push_consumers(p: Planner&, todo: i64[>..<]&, v: i64) {
    let x = p.variables[v];
    for c in x.constraints[..x.count] {
        if c != x.determined_by && p.constraints[c].direction != NONE { todo.push(c); }
    }
}

// Works out the strengths downstream of `c`, which was just satisfied.
fn propagate(p: Planner&, c: i64, mark: i64) {
    var todo: i64[>..<] = [c];
    while todo.len > 0 {
        let d = todo.pop();
        let out = output(p.constraints[d]);
        if p.variables[out].mark == mark { abort("a cycle of constraints"); }
        recalculate(p, d);
        push_consumers(p, todo, out);
    }
}

// Satisfies `c` if it can, and returns the constraint it overrode.
fn satisfy(p: Planner&, c: i64, mark: i64) -> i64 {
    let direction = choose(p, c, mark);
    p.constraints[c].direction = direction;
    if direction == NONE {
        if p.constraints[c].strength == REQUIRED { abort("a required constraint left unsatisfied"); }
        return FREE;
    }
    mark_inputs(p, c, mark);
    let out = output(p.constraints[c]);
    let overridden = p.variables[out].determined_by;
    if overridden != FREE { p.constraints[overridden].direction = NONE; }
    p.variables[out].determined_by = c;
    propagate(p, c, mark);
    p.variables[out].mark = mark;
    return overridden;
}

fn add(p: Planner&, c: i64) {
    p.marks++;
    var overridden = satisfy(p, c, p.marks);
    while overridden != FREE { overridden = satisfy(p, overridden, p.marks); }
}

// Takes `c` away, works out the strengths downstream of its output again, and
// adds back what that left unsatisfied, strongest first.
fn remove(p: Planner&, c: i64) {
    var v = output(p.constraints[c]);
    detach(p, c);
    let o .= p.variables[v];
    o.determined_by = FREE;
    o.walk_strength = WEAKEST;
    o.stay = true;
    var todo: i64[>..<] = [];
    var unsatisfied: i64[>..] = [];
    loop {
        let x = p.variables[v];
        for d in x.constraints[..x.count] {
            if p.constraints[d].direction == NONE {
                unsatisfied.push(d);
            } else if d != x.determined_by {
                recalculate(p, d);
                todo.push(d);
            }
        }
        if todo.len == 0 { break; }
        v = output(p.constraints[todo.pop()]);
    }
    stable_sort(unsatisfied) { a, b => p.constraints[a].strength < p.constraints[b].strength };
    for d in unsatisfied { add(p, d); }
}

fn constrain(p: Planner&, kind: Kind, strength: i64, from: i64, to: i64) -> i64 {
    p.constraints.push(Constraint { kind: kind, strength: strength, direction: NONE, from: from, to: to });
    let c = p.constraints.len - 1;
    attach(p, c);
    add(p, c);
    return c;
}

fn destroy(p: Planner&, c: i64) {
    if p.constraints[c].direction != NONE { remove(p, c); } else { detach(p, c); }
}

// The constraints to run, in order, when the variable `edit` holds changes.
fn make_plan(p: Planner&, edit: i64) -> i64[>..] {
    p.marks++;
    let mark = p.marks;
    var plan: i64[>..] = [];
    var todo: i64[>..<] = [edit];
    while todo.len > 0 {
        let c = todo.pop();
        let d = p.constraints[c];
        let out = output(d);
        let source = p.variables[input(d)];
        let known = is_unary(d) || source.mark == mark || source.stay || source.determined_by == FREE;
        if p.variables[out].mark != mark && known {
            plan.push(c);
            p.variables[out].mark = mark;
            push_consumers(p, todo, out);
        }
    }
    return plan;
}

fn run(p: Planner&, plan: i64[:]) {
    for c in plan { execute(p, c); }
}

// Sets `v` to `value` ten times through an edit constraint, and lets it go.
fn change(p: Planner&, v: i64, value: i64) {
    let edit = constrain(p, Kind.Edit, PREFERRED, v, v);
    let plan = make_plan(p, edit);
    for i in 10 {
        p.variables[v].value = value;
        run(p, plan);
    }
    destroy(p, edit);
}

// A chain of `n` equalities held at its end, its start edited 100 times.
fn chain(n: i64) {
    var variables: Variable[>..] = [];
    var constraints: Constraint[>..] = [];
    var runs = slice_pool<i64> {};
    var p = Planner { marks: 1, variables: variables, constraints: constraints, runs: runs };
    for i in n + 1 { variable(p, 0); }
    for i in n { constrain(p, Kind.Equality, REQUIRED, i, i + 1); }
    constrain(p, Kind.Stay, STRONG_DEFAULT, n, n);
    let edit = constrain(p, Kind.Edit, PREFERRED, 0, 0);
    let plan = make_plan(p, edit);
    for i in 100 {
        p.variables[0].value = i;
        run(p, plan);
    }
    destroy(p, edit);
    print("chain: ", p.marks, " marks, end value ", p.variables[n].value);
}

fn sum_ends(p: Planner&, n: i64) -> i64 {
    var sum = 0;
    for i in n { sum += p.variables[3 + 2 * i].value; }
    return sum;
}

// `n` pairs, each the other scaled by a shared scale and offset, which change.
// Variable 0 is the scale, 1 the offset, and pair i is 2 + 2i and 3 + 2i.
fn projection(n: i64) {
    var variables: Variable[>..] = [];
    var constraints: Constraint[>..] = [];
    var runs = slice_pool<i64> {};
    var p = Planner { marks: 1, variables: variables, constraints: constraints, runs: runs };
    variable(p, 10);
    variable(p, 1000);
    for i in n {
        variable(p, i + 1);
        variable(p, i + 1);
        let from = 2 + 2 * i;
        constrain(p, Kind.Stay, NORMAL, from, from);
        constrain(p, Kind.Scale { scale: 0, offset: 1 }, REQUIRED, from, from + 1);
    }
    let from = 2 * n;
    let to = 2 * n + 1;
    change(p, from, 17);
    let first = p.variables[to].value;
    change(p, to, 1050);
    let second = p.variables[from].value;
    change(p, 0, 5);
    let third = sum_ends(p, n);
    change(p, 1, 2000);
    print("projection: ", p.marks, " marks, values ", first, " ", second, " ", third, " ", sum_ends(p, n));
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: deltablue N"); }
    chain(n);
    projection(n);
}
