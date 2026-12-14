// DeltaBlue: an incremental constraint solver, on a chain of N variables and on
// N scaled pairs of variables.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/deltablue.h and
// deltablue.cpp (Mario Wolczko's terms, see AWFY's LICENSE.md), changed to take
// its size as an argument and to print the marks each test used. Variables and
// constraints live in vectors and name each other by index, a strength is its
// number, without the dictionaries that look it up by name, and a constraint's
// kind is an enum its methods match on.

// Strengths, strongest first: a smaller number is stronger.
const REQUIRED: i32 = -800;
const PREFERRED: i32 = -400;
const STRONG_DEFAULT: i32 = -200;
const DEFAULT: i32 = 0;
const ABSOLUTE_WEAKEST: i32 = 10000;

fn stronger(s: i32, t: i32) -> bool {
    s < t
}

fn weaker(s: i32, t: i32) -> bool {
    s > t
}

fn weakest(s: i32, t: i32) -> i32 {
    if weaker(t, s) { t } else { s }
}

#[derive(Clone, Copy, PartialEq)]
enum Direction {
    Forward,
    Backward,
    None,
}

#[derive(Clone, Copy)]
enum Kind {
    Edit {
        output: usize,
        satisfied: bool,
    },
    Stay {
        output: usize,
        satisfied: bool,
    },
    Equality {
        v1: usize,
        v2: usize,
        direction: Direction,
    },
    Scale {
        v1: usize,
        v2: usize,
        direction: Direction,
        scale: usize,
        offset: usize,
    },
}

struct Constraint {
    strength: i32,
    kind: Kind,
}

struct Variable {
    value: i32,
    constraints: Vec<usize>,
    determined_by: Option<usize>,
    mark: i32,
    walk_strength: i32,
    stay: bool,
}

// AWFY's own sort, a quicksort on the median of three.
fn sort_range<T: Copy>(v: &mut [T], i: usize, j: usize, c: &impl Fn(T, T) -> i32) {
    let n = j + 1 - i;
    if n <= 1 {
        return;
    }
    let mut di = v[i];
    let mut dj = v[j];
    if c(di, dj) > 0 {
        v.swap(i, j);
        std::mem::swap(&mut di, &mut dj);
    }
    if n > 2 {
        let ij = (i + j) / 2;
        let mut dij = v[ij];
        if c(di, dij) <= 0 {
            if c(dij, dj) > 0 {
                v.swap(j, ij);
                dij = dj;
            }
        } else {
            v.swap(i, ij);
            dij = di;
        }
        if n > 3 {
            let mut k = i;
            let mut l = j - 1;
            loop {
                while k <= l && c(dij, v[l]) <= 0 {
                    l -= 1;
                }
                k += 1;
                while k <= l && c(v[k], dij) <= 0 {
                    k += 1;
                }
                if k > l {
                    break;
                }
                v.swap(k, l);
            }
            sort_range(v, i, l, c);
            sort_range(v, k, j, c);
        }
    }
}

fn sort<T: Copy>(v: &mut [T], c: impl Fn(T, T) -> i32) {
    if !v.is_empty() {
        let last = v.len() - 1;
        sort_range(v, 0, last, &c);
    }
}

struct Planner {
    current_mark: i32,
    variables: Vec<Variable>,
    constraints: Vec<Constraint>,
}

impl Planner {
    fn new() -> Self {
        Planner {
            current_mark: 1,
            variables: Vec::new(),
            constraints: Vec::new(),
        }
    }

    fn variable(&mut self, value: i32) -> usize {
        self.variables.push(Variable {
            value,
            constraints: Vec::with_capacity(2),
            determined_by: None,
            mark: 0,
            walk_strength: ABSOLUTE_WEAKEST,
            stay: true,
        });
        self.variables.len() - 1
    }

    fn new_mark(&mut self) -> i32 {
        self.current_mark += 1;
        self.current_mark
    }

    fn is_input(&self, c: usize) -> bool {
        matches!(self.constraints[c].kind, Kind::Edit { .. })
    }

    fn is_satisfied(&self, c: usize) -> bool {
        match self.constraints[c].kind {
            Kind::Edit { satisfied, .. } | Kind::Stay { satisfied, .. } => satisfied,
            Kind::Equality { direction, .. } | Kind::Scale { direction, .. } => {
                direction != Direction::None
            }
        }
    }

    // The variables a constraint touches.
    fn variables_of(&self, c: usize) -> Vec<usize> {
        match self.constraints[c].kind {
            Kind::Edit { output, .. } | Kind::Stay { output, .. } => vec![output],
            Kind::Equality { v1, v2, .. } => vec![v1, v2],
            Kind::Scale {
                v1,
                v2,
                scale,
                offset,
                ..
            } => vec![v1, v2, scale, offset],
        }
    }

    fn mark_unsatisfied(&mut self, c: usize) {
        match &mut self.constraints[c].kind {
            Kind::Edit { satisfied, .. } | Kind::Stay { satisfied, .. } => *satisfied = false,
            Kind::Equality { direction, .. } | Kind::Scale { direction, .. } => {
                *direction = Direction::None
            }
        }
    }

    fn add_to_graph(&mut self, c: usize) {
        for v in self.variables_of(c) {
            self.variables[v].constraints.push(c);
        }
        self.mark_unsatisfied(c);
    }

    fn remove_from_graph(&mut self, c: usize) {
        for v in self.variables_of(c) {
            let variable = &mut self.variables[v];
            variable.constraints.retain(|&d| d != c);
            if variable.determined_by == Some(c) {
                variable.determined_by = None;
            }
        }
        self.mark_unsatisfied(c);
    }

    fn choose_method(&mut self, c: usize, mark: i32) {
        let strength = self.constraints[c].strength;
        let vars = &self.variables;
        match &mut self.constraints[c].kind {
            Kind::Edit { output, satisfied } | Kind::Stay { output, satisfied } => {
                let out = &vars[*output];
                *satisfied = out.mark != mark && stronger(strength, out.walk_strength);
            }
            Kind::Equality { v1, v2, direction }
            | Kind::Scale {
                v1, v2, direction, ..
            } => {
                let (v1, v2) = (&vars[*v1], &vars[*v2]);
                *direction = if v1.mark == mark {
                    if v2.mark != mark && stronger(strength, v2.walk_strength) {
                        Direction::Forward
                    } else {
                        Direction::None
                    }
                } else if v2.mark == mark {
                    if v1.mark != mark && stronger(strength, v1.walk_strength) {
                        Direction::Backward
                    } else {
                        Direction::None
                    }
                } else if weaker(v1.walk_strength, v2.walk_strength) {
                    if stronger(strength, v1.walk_strength) {
                        Direction::Backward
                    } else {
                        Direction::None
                    }
                } else if stronger(strength, v2.walk_strength) {
                    Direction::Forward
                } else {
                    Direction::None
                };
            }
        }
    }

    fn execute(&mut self, c: usize) {
        let vars = &mut self.variables;
        match self.constraints[c].kind {
            Kind::Edit { .. } | Kind::Stay { .. } => {}
            Kind::Equality { v1, v2, direction } => {
                if direction == Direction::Forward {
                    vars[v2].value = vars[v1].value;
                } else {
                    vars[v1].value = vars[v2].value;
                }
            }
            Kind::Scale {
                v1,
                v2,
                direction,
                scale,
                offset,
            } => {
                if direction == Direction::Forward {
                    vars[v2].value = vars[v1].value * vars[scale].value + vars[offset].value;
                } else {
                    vars[v1].value = (vars[v2].value - vars[offset].value) / vars[scale].value;
                }
            }
        }
    }

    fn inputs(&self, c: usize) -> Vec<usize> {
        match self.constraints[c].kind {
            Kind::Edit { .. } | Kind::Stay { .. } => vec![],
            Kind::Equality { v1, v2, direction } => {
                vec![if direction == Direction::Forward {
                    v1
                } else {
                    v2
                }]
            }
            Kind::Scale {
                v1,
                v2,
                direction,
                scale,
                offset,
            } => {
                vec![
                    if direction == Direction::Forward {
                        v1
                    } else {
                        v2
                    },
                    scale,
                    offset,
                ]
            }
        }
    }

    // Whether every input is known: AWFY's scale constraint asks only of its
    // end, as a binary constraint does, not of its scale and offset.
    fn inputs_known(&self, c: usize, mark: i32) -> bool {
        let input = match self.constraints[c].kind {
            Kind::Edit { .. } | Kind::Stay { .. } => return true,
            Kind::Equality { v1, v2, direction }
            | Kind::Scale {
                v1, v2, direction, ..
            } => {
                if direction == Direction::Forward {
                    v1
                } else {
                    v2
                }
            }
        };
        let v = &self.variables[input];
        v.mark == mark || v.stay || v.determined_by.is_none()
    }

    fn output(&self, c: usize) -> usize {
        match self.constraints[c].kind {
            Kind::Edit { output, .. } | Kind::Stay { output, .. } => output,
            Kind::Equality { v1, v2, direction }
            | Kind::Scale {
                v1, v2, direction, ..
            } => {
                if direction == Direction::Forward {
                    v2
                } else {
                    v1
                }
            }
        }
    }

    fn recalculate(&mut self, c: usize) {
        let strength = self.constraints[c].strength;
        match self.constraints[c].kind {
            Kind::Edit { output, .. } | Kind::Stay { output, .. } => {
                let input = self.is_input(c);
                let out = &mut self.variables[output];
                out.walk_strength = strength;
                out.stay = !input;
                if out.stay {
                    self.execute(c);
                }
            }
            Kind::Equality { v1, v2, direction }
            | Kind::Scale {
                v1, v2, direction, ..
            } => {
                let (input, output) = if direction == Direction::Forward {
                    (v1, v2)
                } else {
                    (v2, v1)
                };
                let mut stay = self.variables[input].stay;
                if let Kind::Scale { scale, offset, .. } = self.constraints[c].kind {
                    stay = stay && self.variables[scale].stay && self.variables[offset].stay;
                }
                let walk = weakest(strength, self.variables[input].walk_strength);
                let out = &mut self.variables[output];
                out.walk_strength = walk;
                out.stay = stay;
                if stay {
                    self.execute(c);
                }
            }
        }
    }

    fn add_constraint(&mut self, strength: i32, kind: Kind) -> usize {
        self.constraints.push(Constraint { strength, kind });
        let c = self.constraints.len() - 1;
        self.add_to_graph(c);
        self.incremental_add(c);
        c
    }

    fn edit(&mut self, v: usize, strength: i32) -> usize {
        self.add_constraint(
            strength,
            Kind::Edit {
                output: v,
                satisfied: false,
            },
        )
    }

    fn stay(&mut self, v: usize, strength: i32) -> usize {
        self.add_constraint(
            strength,
            Kind::Stay {
                output: v,
                satisfied: false,
            },
        )
    }

    fn equality(&mut self, v1: usize, v2: usize, strength: i32) -> usize {
        self.add_constraint(
            strength,
            Kind::Equality {
                v1,
                v2,
                direction: Direction::None,
            },
        )
    }

    fn scale(&mut self, src: usize, scale: usize, offset: usize, dest: usize, strength: i32) {
        let direction = Direction::None;
        self.add_constraint(
            strength,
            Kind::Scale {
                v1: src,
                v2: dest,
                direction,
                scale,
                offset,
            },
        );
    }

    fn destroy_constraint(&mut self, c: usize) {
        if self.is_satisfied(c) {
            self.incremental_remove(c);
        }
        self.remove_from_graph(c);
    }

    fn satisfy(&mut self, c: usize, mark: i32) -> Option<usize> {
        self.choose_method(c, mark);
        if !self.is_satisfied(c) {
            if self.constraints[c].strength == REQUIRED {
                panic!("Could not satisfy a required constraint");
            }
            return None;
        }
        for input in self.inputs(c) {
            self.variables[input].mark = mark;
        }
        let out = self.output(c);
        let overridden = self.variables[out].determined_by;
        if let Some(o) = overridden {
            self.mark_unsatisfied(o);
        }
        self.variables[out].determined_by = Some(c);
        if !self.add_propagate(c, mark) {
            panic!("Cycle encountered");
        }
        self.variables[out].mark = mark;
        overridden
    }

    fn incremental_add(&mut self, c: usize) {
        let mark = self.new_mark();
        let mut overridden = self.satisfy(c, mark);
        while let Some(o) = overridden {
            overridden = self.satisfy(o, mark);
        }
    }

    fn incremental_remove(&mut self, c: usize) {
        let out = self.output(c);
        self.mark_unsatisfied(c);
        self.remove_from_graph(c);
        for u in self.remove_propagate_from(out) {
            self.incremental_add(u);
        }
    }

    fn add_constraints_consuming_to(&self, v: usize, coll: &mut Vec<usize>) {
        let determining = self.variables[v].determined_by;
        for &c in &self.variables[v].constraints {
            if Some(c) != determining && self.is_satisfied(c) {
                coll.push(c);
            }
        }
    }

    fn add_propagate(&mut self, c: usize, mark: i32) -> bool {
        let mut todo = vec![c];
        let mut first = 0;
        while first < todo.len() {
            let d = todo[first];
            first += 1;
            if self.variables[self.output(d)].mark == mark {
                self.incremental_remove(c);
                return false;
            }
            self.recalculate(d);
            self.add_constraints_consuming_to(self.output(d), &mut todo);
        }
        true
    }

    fn remove_propagate_from(&mut self, out: usize) -> Vec<usize> {
        let mut unsatisfied = Vec::new();
        let variable = &mut self.variables[out];
        variable.determined_by = None;
        variable.walk_strength = ABSOLUTE_WEAKEST;
        variable.stay = true;
        let mut todo = vec![out];
        let mut first = 0;
        while first < todo.len() {
            let v = todo[first];
            first += 1;
            for &c in &self.variables[v].constraints {
                if !self.is_satisfied(c) {
                    unsatisfied.push(c);
                }
            }
            let mut consuming = Vec::new();
            self.add_constraints_consuming_to(v, &mut consuming);
            for c in consuming {
                self.recalculate(c);
                todo.push(self.output(c));
            }
        }
        let constraints = &self.constraints;
        sort(&mut unsatisfied, |c1, c2| {
            if stronger(constraints[c1].strength, constraints[c2].strength) {
                -1
            } else {
                1
            }
        });
        unsatisfied
    }

    fn make_plan(&mut self, mut todo: Vec<usize>) -> Vec<usize> {
        let mark = self.new_mark();
        let mut plan = Vec::with_capacity(15);
        let mut first = 0;
        while first < todo.len() {
            let c = todo[first];
            first += 1;
            let out = self.output(c);
            if self.variables[out].mark != mark && self.inputs_known(c, mark) {
                plan.push(c);
                self.variables[out].mark = mark;
                self.add_constraints_consuming_to(out, &mut todo);
            }
        }
        plan
    }

    fn extract_plan_from_constraints(&mut self, constraints: &[usize]) -> Vec<usize> {
        let sources = constraints
            .iter()
            .copied()
            .filter(|&c| self.is_input(c) && self.is_satisfied(c));
        let sources = sources.collect();
        self.make_plan(sources)
    }

    fn execute_plan(&mut self, plan: &[usize]) {
        for &c in plan {
            self.execute(c);
        }
    }

    fn change(&mut self, var: usize, new_value: i32) {
        let edit = self.edit(var, PREFERRED);
        let plan = self.extract_plan_from_constraints(&[edit]);
        for _ in 0..10 {
            self.variables[var].value = new_value;
            self.execute_plan(&plan);
        }
        self.destroy_constraint(edit);
    }
}

// Returns the marks the planner used.
fn chain_test(n: usize) -> i32 {
    let mut planner = Planner::new();
    let vars: Vec<usize> = (0..=n).map(|_| planner.variable(0)).collect();
    for i in 0..n {
        planner.equality(vars[i], vars[i + 1], REQUIRED);
    }
    planner.stay(vars[n], STRONG_DEFAULT);

    let edit = planner.edit(vars[0], PREFERRED);
    let plan = planner.extract_plan_from_constraints(&[edit]);
    for i in 0..100 {
        planner.variables[vars[0]].value = i;
        planner.execute_plan(&plan);
        assert!(planner.variables[vars[n]].value == i, "Chain test failed!");
    }
    planner.destroy_constraint(edit);
    planner.current_mark
}

fn projection_test(n: usize) -> i32 {
    let mut planner = Planner::new();
    let mut dests = Vec::new();
    let scale = planner.variable(10);
    let offset = planner.variable(1000);
    let (mut src, mut dst) = (0, 0);
    for i in 1..=n as i32 {
        src = planner.variable(i);
        dst = planner.variable(i);
        dests.push(dst);
        planner.stay(src, DEFAULT);
        planner.scale(src, scale, offset, dst, REQUIRED);
    }

    planner.change(src, 17);
    assert!(
        planner.variables[dst].value == 1170,
        "Projection test 1 failed!"
    );

    planner.change(dst, 1050);
    assert!(
        planner.variables[src].value == 5,
        "Projection test 2 failed!"
    );

    planner.change(scale, 5);
    for i in 0..n - 1 {
        let value = planner.variables[dests[i]].value;
        assert!(
            value == (i as i32 + 1) * 5 + 1000,
            "Projection test 3 failed!"
        );
    }

    planner.change(offset, 2000);
    for i in 0..n - 1 {
        let value = planner.variables[dests[i]].value;
        assert!(
            value == (i as i32 + 1) * 5 + 2000,
            "Projection test 4 failed!"
        );
    }
    planner.current_mark
}

fn main() {
    let n: usize = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: deltablue SIZE");
            std::process::exit(2);
        }
    };
    let chain = chain_test(n);
    let projection = projection_test(n);
    println!("verified");
    println!("chain test marks: {chain}");
    println!("projection test marks: {projection}");
}
