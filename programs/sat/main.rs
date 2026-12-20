// SAT: decide random 3-SAT instances by DPLL with two watched literals.

// 4.26 clauses a variable, where random 3-SAT is hardest.
const VARIABLES: usize = 60;
const CLAUSES: usize = 256;

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// A literal is twice its variable, plus one if negated. A clause watches its first two.
struct Solver {
    clauses: Vec<[usize; 3]>,
    watches: Vec<Vec<usize>>,
    value: [i8; VARIABLES], // 1 true, -1 false, 0 not yet
    trail: Vec<usize>,
    propagated: usize,
    decisions: u64,
}

impl Solver {
    fn new(clauses: Vec<[usize; 3]>) -> Solver {
        let mut watches = vec![Vec::new(); 2 * VARIABLES];
        for (c, literals) in clauses.iter().enumerate() {
            watches[literals[0]].push(c);
            watches[literals[1]].push(c);
        }
        Solver {
            clauses,
            watches,
            value: [0; VARIABLES],
            trail: Vec::with_capacity(VARIABLES),
            propagated: 0,
            decisions: 0,
        }
    }

    fn truth(&self, literal: usize) -> i8 {
        let value = self.value[literal >> 1];
        if literal & 1 == 1 { -value } else { value }
    }

    fn assign(&mut self, literal: usize) {
        self.value[literal >> 1] = if literal & 1 == 1 { -1 } else { 1 };
        self.trail.push(literal);
    }

    /// Whether the trail's literals imply others without making a clause false.
    fn propagate(&mut self) -> bool {
        while self.propagated < self.trail.len() {
            let falsified = self.trail[self.propagated] ^ 1;
            self.propagated += 1;
            let mut watching = std::mem::take(&mut self.watches[falsified]);
            let mut kept = 0;
            let mut conflict = false;
            for i in 0..watching.len() {
                let c = watching[i];
                let literals = &mut self.clauses[c];
                if literals[0] == falsified {
                    literals.swap(0, 1);
                }
                let [first, _, third] = *literals;
                if self.truth(first) > 0 {
                    watching[kept] = c;
                    kept += 1;
                } else if self.truth(third) >= 0 {
                    self.clauses[c].swap(1, 2);
                    self.watches[third].push(c);
                } else if self.truth(first) == 0 {
                    watching[kept] = c;
                    kept += 1;
                    self.assign(first);
                } else {
                    watching.copy_within(i.., kept);
                    kept += watching.len() - i;
                    conflict = true;
                    break;
                }
            }
            watching.truncate(kept);
            self.watches[falsified] = watching;
            if conflict {
                return false;
            }
        }
        true
    }

    fn solve(&mut self) -> bool {
        if !self.propagate() {
            return false;
        }
        let Some(v) = self.value.iter().position(|&value| value == 0) else {
            return true;
        };
        self.decisions += 1;
        let mark = self.trail.len();
        for negated in 0..2 {
            self.assign(2 * v + negated);
            if self.solve() {
                return true;
            }
            for literal in self.trail.drain(mark..) {
                self.value[literal >> 1] = 0;
            }
            self.propagated = mark;
        }
        false
    }
}

fn generate(state: &mut u64) -> Vec<[usize; 3]> {
    (0..CLAUSES)
        .map(|_| {
            let mut literals = [0; 3];
            for k in 0..3 {
                let mut r = next_random(state);
                while literals[..k]
                    .iter()
                    .any(|&literal| literal >> 1 == (r % VARIABLES as u64) as usize)
                {
                    r = next_random(state);
                }
                literals[k] = (r % VARIABLES as u64) as usize * 2 + (r >> 63) as usize;
            }
            literals
        })
        .collect()
}

fn main() {
    let instances: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let mut state = 0;
    let (mut satisfiable, mut decisions) = (0, 0);
    for _ in 0..instances {
        let mut solver = Solver::new(generate(&mut state));
        if solver.solve() {
            satisfiable += 1;
        }
        decisions += solver.decisions;
    }
    println!("{} {} {}", satisfiable, instances - satisfiable, decisions);
}
