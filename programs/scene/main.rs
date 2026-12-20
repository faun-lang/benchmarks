// Scene: move nodes of a tree that turn and shift what is under them, placing every node anew each frame.

const FRAMES: usize = 100;
const MOVES: usize = 100;

/// A turn by the angle whose cosine and sine are `c` and `s`, then a shift by `x` and `y`.
#[derive(Clone, Copy)]
struct Transform {
    c: f64,
    s: f64,
    x: f64,
    y: f64,
}

const IDENTITY: Transform = Transform {
    c: 1.0,
    s: 0.0,
    x: 0.0,
    y: 0.0,
};

impl Transform {
    fn new(r: u64) -> Transform {
        let a = (r % 64) as f64 - 31.5;
        let b = ((r >> 8) % 64) as f64 - 31.5;
        let length = (a * a + b * b).sqrt();
        Transform {
            c: a / length,
            s: b / length,
            x: ((r >> 16) % 64) as f64 - 32.0,
            y: ((r >> 24) % 64) as f64 - 32.0,
        }
    }

    /// `local` carried out, and then `self`.
    fn then(&self, local: &Transform) -> Transform {
        Transform {
            c: self.c * local.c - self.s * local.s,
            s: self.s * local.c + self.c * local.s,
            x: self.c * local.x - self.s * local.y + self.x,
            y: self.s * local.x + self.c * local.y + self.y,
        }
    }
}

/// SplitMix64.
struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }
}

struct Node {
    local: Transform,
    world: Transform,
    children: Vec<Box<Node>>,
}

impl Node {
    fn build(random: &mut Random, depth: u64, nodes: &mut u64) -> Box<Node> {
        let r = random.next();
        let count = if depth > 0 { 1 + (r >> 32) % 4 } else { 0 };
        *nodes += 1;
        let mut children = Vec::new();
        for _ in 0..count {
            children.push(Node::build(random, depth - 1, nodes));
        }
        Box::new(Node {
            local: Transform::new(r),
            world: IDENTITY,
            children,
        })
    }

    /// Places the node and those under it, returning the sum of the whole parts of each one's x + y.
    fn place(&mut self, parent: &Transform) -> i64 {
        self.world = parent.then(&self.local);
        let mut sum = (self.world.x + self.world.y) as i64;
        for child in &mut self.children {
            sum += child.place(&self.world);
        }
        sum
    }
}

fn main() {
    let depth: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let mut random = Random(42);
    let mut nodes = 0;
    let mut root = Node::build(&mut random, depth, &mut nodes);
    let mut total = 0;
    for _ in 0..FRAMES {
        for _ in 0..MOVES {
            let mut node = &mut root;
            let mut steps = random.next() % (depth + 1);
            while steps > 0 && !node.children.is_empty() {
                let i = random.next() % node.children.len() as u64;
                node = &mut node.children[i as usize];
                steps -= 1;
            }
            node.local = Transform::new(random.next());
        }
        total += root.place(&IDENTITY);
    }
    println!("{nodes} {total}");
}
