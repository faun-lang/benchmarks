// DeltaBlue: solve constraints incrementally, on a chain of equalities and on scaled pairs.

// Strengths, strongest first: a smaller number is stronger.
const REQUIRED: i32 = -800;
const PREFERRED: i32 = -400;
const STRONG_DEFAULT: i32 = -200;
const NORMAL: i32 = 0;
const WEAKEST: i32 = 10000;

#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Edit,
    Stay,
    Equality,
    Scale { scale: usize, offset: usize },
}

#[derive(Clone, Copy, PartialEq)]
enum Direction {
    None,
    Forward,
    Backward,
}

/// Runs forward from `from` to `to`, backward, or not at all. An edit or a
/// stay constraint has only `to`, and `from` is the same. A scale constraint
/// keeps to = from * scale + offset.
struct Constraint {
    kind: Kind,
    strength: i32,
    direction: Direction,
    from: usize,
    to: usize,
}

impl Constraint {
    fn is_unary(&self) -> bool {
        matches!(self.kind, Kind::Edit | Kind::Stay)
    }

    fn ends(&self) -> Vec<usize> {
        match self.kind {
            Kind::Edit | Kind::Stay => vec![self.to],
            Kind::Equality => vec![self.from, self.to],
            Kind::Scale { scale, offset } => vec![self.from, self.to, scale, offset],
        }
    }

    fn input(&self) -> usize {
        if self.direction == Direction::Forward {
            self.from
        } else {
            self.to
        }
    }

    fn output(&self) -> usize {
        if self.direction == Direction::Backward {
            self.from
        } else {
            self.to
        }
    }
}

struct Variable {
    value: i64,
    constraints: Vec<usize>,
    determined_by: Option<usize>,
    mark: u64,
    walk_strength: i32,
    stay: bool,
}

struct Planner {
    variables: Vec<Variable>,
    constraints: Vec<Constraint>,
    marks: u64,
}

impl Planner {
    fn new(values: impl Iterator<Item = i64>) -> Planner {
        let variables = values
            .map(|value| Variable {
                value,
                constraints: Vec::new(),
                determined_by: None,
                mark: 0,
                walk_strength: WEAKEST,
                stay: true,
            })
            .collect();
        Planner {
            variables,
            constraints: Vec::new(),
            marks: 1,
        }
    }

    fn new_mark(&mut self) -> u64 {
        self.marks += 1;
        self.marks
    }

    fn detach(&mut self, c: usize) {
        for v in self.constraints[c].ends() {
            let variable = &mut self.variables[v];
            variable.constraints.retain(|&d| d != c);
            if variable.determined_by == Some(c) {
                variable.determined_by = None;
            }
        }
        self.constraints[c].direction = Direction::None;
    }

    /// Towards the end that is not marked, or else the weaker end, if the
    /// constraint is stronger than that end.
    fn choose(&self, c: usize, mark: u64) -> Direction {
        let constraint = &self.constraints[c];
        let (from, to) = (
            &self.variables[constraint.from],
            &self.variables[constraint.to],
        );
        let forward = constraint.is_unary()
            || from.mark == mark
            || (to.mark != mark && from.walk_strength <= to.walk_strength);
        let out = if forward { to } else { from };
        if out.mark == mark || constraint.strength >= out.walk_strength {
            Direction::None
        } else if forward {
            Direction::Forward
        } else {
            Direction::Backward
        }
    }

    fn execute(&mut self, c: usize) {
        let Constraint {
            kind,
            direction,
            from,
            to,
            ..
        } = self.constraints[c];
        let value = |v: usize| self.variables[v].value;
        let (out, value) = match (kind, direction) {
            (Kind::Equality, Direction::Forward) => (to, value(from)),
            (Kind::Equality, _) => (from, value(to)),
            (Kind::Scale { scale, offset }, Direction::Forward) => {
                (to, value(from) * value(scale) + value(offset))
            }
            (Kind::Scale { scale, offset }, _) => {
                (from, (value(to) - value(offset)) / value(scale))
            }
            _ => return,
        };
        self.variables[out].value = value;
    }

    /// Gives the output the strength and stay its inputs give it, and works
    /// it out where it stays.
    fn recalculate(&mut self, c: usize) {
        let constraint = &self.constraints[c];
        let (strength, stay) = match constraint.kind {
            Kind::Edit => (constraint.strength, false),
            Kind::Stay => (constraint.strength, true),
            kind => {
                let input = &self.variables[constraint.input()];
                let stay = match kind {
                    Kind::Scale { scale, offset } => {
                        self.variables[scale].stay && self.variables[offset].stay
                    }
                    _ => true,
                };
                (
                    input.walk_strength.max(constraint.strength),
                    input.stay && stay,
                )
            }
        };
        let out = &mut self.variables[constraint.output()];
        out.walk_strength = strength;
        out.stay = stay;
        if stay {
            self.execute(c);
        }
    }

    fn mark_inputs(&mut self, c: usize, mark: u64) {
        let constraint = &self.constraints[c];
        let inputs = match constraint.kind {
            Kind::Edit | Kind::Stay => vec![],
            Kind::Equality => vec![constraint.input()],
            Kind::Scale { scale, offset } => vec![constraint.input(), scale, offset],
        };
        for v in inputs {
            self.variables[v].mark = mark;
        }
    }

    /// The satisfied constraints on `v`, but for the one that determines it.
    fn consumers(&self, v: usize) -> impl Iterator<Item = usize> {
        let variable = &self.variables[v];
        variable.constraints.iter().copied().filter(move |&c| {
            Some(c) != variable.determined_by && self.constraints[c].direction != Direction::None
        })
    }

    /// Works out the strengths downstream of `c`, which was just satisfied.
    fn propagate(&mut self, c: usize, mark: u64) {
        let mut todo = vec![c];
        while let Some(d) = todo.pop() {
            let out = self.constraints[d].output();
            assert!(self.variables[out].mark != mark, "a cycle of constraints");
            self.recalculate(d);
            todo.extend(self.consumers(out));
        }
    }

    /// Satisfies `c` if it can, and returns the constraint it overrode.
    fn satisfy(&mut self, c: usize, mark: u64) -> Option<usize> {
        let direction = self.choose(c, mark);
        self.constraints[c].direction = direction;
        if direction == Direction::None {
            assert!(
                self.constraints[c].strength != REQUIRED,
                "a required constraint left unsatisfied"
            );
            return None;
        }
        self.mark_inputs(c, mark);
        let out = self.constraints[c].output();
        let overridden = self.variables[out].determined_by.replace(c);
        if let Some(o) = overridden {
            self.constraints[o].direction = Direction::None;
        }
        self.propagate(c, mark);
        self.variables[out].mark = mark;
        overridden
    }

    fn add(&mut self, c: usize) {
        let mark = self.new_mark();
        let mut overridden = self.satisfy(c, mark);
        while let Some(o) = overridden {
            overridden = self.satisfy(o, mark);
        }
    }

    /// Takes `c` away, works out the strengths downstream of its output
    /// again, and adds back what that left unsatisfied, strongest first.
    fn remove(&mut self, c: usize) {
        let mut v = self.constraints[c].output();
        self.detach(c);
        let variable = &mut self.variables[v];
        variable.determined_by = None;
        variable.walk_strength = WEAKEST;
        variable.stay = true;
        let (mut todo, mut unsatisfied) = (vec![], vec![]);
        loop {
            for i in 0..self.variables[v].constraints.len() {
                let d = self.variables[v].constraints[i];
                if self.constraints[d].direction == Direction::None {
                    unsatisfied.push(d);
                } else if Some(d) != self.variables[v].determined_by {
                    self.recalculate(d);
                    todo.push(d);
                }
            }
            let Some(d) = todo.pop() else { break };
            v = self.constraints[d].output();
        }
        unsatisfied.sort_by_key(|&d| self.constraints[d].strength);
        for d in unsatisfied {
            self.add(d);
        }
    }

    fn constrain(&mut self, kind: Kind, strength: i32, from: usize, to: usize) -> usize {
        let c = self.constraints.len();
        let direction = Direction::None;
        self.constraints.push(Constraint {
            kind,
            strength,
            direction,
            from,
            to,
        });
        for v in self.constraints[c].ends() {
            self.variables[v].constraints.push(c);
        }
        self.add(c);
        c
    }

    fn destroy(&mut self, c: usize) {
        if self.constraints[c].direction != Direction::None {
            self.remove(c);
        } else {
            self.detach(c);
        }
    }

    /// The constraints to run, in order, when the variable `edit` holds
    /// changes.
    fn make_plan(&mut self, edit: usize) -> Vec<usize> {
        let mark = self.new_mark();
        let (mut plan, mut todo) = (vec![], vec![edit]);
        while let Some(c) = todo.pop() {
            let constraint = &self.constraints[c];
            let (out, input) = (constraint.output(), &self.variables[constraint.input()]);
            let known = constraint.is_unary()
                || input.mark == mark
                || input.stay
                || input.determined_by.is_none();
            if self.variables[out].mark != mark && known {
                plan.push(c);
                self.variables[out].mark = mark;
                todo.extend(self.consumers(out));
            }
        }
        plan
    }

    fn run(&mut self, plan: &[usize]) {
        for &c in plan {
            self.execute(c);
        }
    }

    /// Sets `v` to `value` ten times through an edit constraint, and lets it
    /// go.
    fn change(&mut self, v: usize, value: i64) {
        let edit = self.constrain(Kind::Edit, PREFERRED, v, v);
        let plan = self.make_plan(edit);
        for _ in 0..10 {
            self.variables[v].value = value;
            self.run(&plan);
        }
        self.destroy(edit);
    }
}

/// A chain of `n` equalities held at its end, its start edited 100 times.
fn chain(n: usize) {
    let mut planner = Planner::new((0..=n).map(|_| 0));
    for i in 0..n {
        planner.constrain(Kind::Equality, REQUIRED, i, i + 1);
    }
    planner.constrain(Kind::Stay, STRONG_DEFAULT, n, n);
    let edit = planner.constrain(Kind::Edit, PREFERRED, 0, 0);
    let plan = planner.make_plan(edit);
    for i in 0..100 {
        planner.variables[0].value = i;
        planner.run(&plan);
    }
    planner.destroy(edit);
    println!(
        "chain: {} marks, end value {}",
        planner.marks, planner.variables[n].value
    );
}

/// `n` pairs, each the other scaled by a shared scale and offset, which
/// change. Variable 0 is the scale, 1 the offset, and pair i is 2 + 2i and
/// 3 + 2i.
fn projection(n: usize) {
    let pairs = (1..=n as i64).flat_map(|value| [value, value]);
    let mut planner = Planner::new([10, 1000].into_iter().chain(pairs));
    let (scale, offset) = (0, 1);
    for i in 0..n {
        let (from, to) = (2 + 2 * i, 3 + 2 * i);
        planner.constrain(Kind::Stay, NORMAL, from, from);
        planner.constrain(Kind::Scale { scale, offset }, REQUIRED, from, to);
    }
    let sum =
        |planner: &Planner| -> i64 { (0..n).map(|i| planner.variables[3 + 2 * i].value).sum() };
    let (from, to) = (2 * n, 2 * n + 1);
    planner.change(from, 17);
    let first = planner.variables[to].value;
    planner.change(to, 1050);
    let second = planner.variables[from].value;
    planner.change(scale, 5);
    let third = sum(&planner);
    planner.change(offset, 2000);
    let fourth = sum(&planner);
    println!(
        "projection: {} marks, values {first} {second} {third} {fourth}",
        planner.marks
    );
}

fn main() {
    let n = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(100);
    chain(n);
    projection(n);
}
