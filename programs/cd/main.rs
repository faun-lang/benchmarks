// CD: detect aircraft that come within a mile of each other, testing only those that share a voxel.
use std::collections::HashMap;

const FRAMES: usize = 100;
const WIDTH: f64 = 1000.0;
const HEIGHT: f64 = 10.0;

#[derive(Clone, Copy)]
struct Vector {
    x: f64,
    y: f64,
    z: f64,
}

impl Vector {
    fn minus(self, other: Vector) -> Vector {
        Vector {
            x: self.x - other.x,
            y: self.y - other.y,
            z: self.z - other.z,
        }
    }

    fn dot(self, other: Vector) -> f64 {
        self.x * other.x + self.y * other.y + self.z * other.z
    }
}

struct Aircraft {
    position: Vector,
    velocity: Vector,
}

struct Motion {
    from: Vector,
    to: Vector,
}

impl Motion {
    /// Whether the motion passes within half a mile of voxel (x, y), seen from above.
    fn touches(&self, x: i64, y: i64) -> bool {
        let (first_x, last_x) = between((2 * x) as f64, self.from.x, self.to.x - self.from.x);
        let (first_y, last_y) = between((2 * y) as f64, self.from.y, self.to.y - self.from.y);
        first_x.max(first_y).max(0.0) <= last_x.min(last_y).min(1.0)
    }

    /// Whether the two aircraft come within a mile of each other during their motions.
    fn collides(&self, other: &Motion) -> bool {
        let p = other.from.minus(self.from);
        let w = other.to.minus(other.from).minus(self.to.minus(self.from));
        let a = w.dot(w);
        let b = 2.0 * p.dot(w);
        let c = p.dot(p) - 1.0;
        if a == 0.0 {
            return c <= 0.0;
        }
        let discriminant = b * b - 4.0 * a * c;
        if discriminant < 0.0 {
            return false;
        }
        let root = discriminant.sqrt();
        (-b - root) / (2.0 * a) <= 1.0 && (-b + root) / (2.0 * a) >= 0.0
    }
}

/// The times from 0 to 1 at which a point moving from `from` by `by` is within
/// half a mile of the voxel that starts at `low`, as the first and last.
fn between(low: f64, from: f64, by: f64) -> (f64, f64) {
    let (low, high) = (low - 0.5, low + 2.5);
    if by == 0.0 {
        return if low <= from && from <= high {
            (0.0, 1.0)
        } else {
            (1.0, 0.0)
        };
    }
    let (a, b) = ((low - from) / by, (high - from) / by);
    (a.min(b), a.max(b))
}

struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }

    fn uniform(&mut self) -> f64 {
        (self.next() >> 11) as f64 / 9007199254740992.0
    }
}

/// Moves along one axis, bouncing off the walls at 0 and `limit`.
fn fly(position: &mut f64, velocity: &mut f64, limit: f64) {
    *position += *velocity;
    if *position < 0.0 {
        *position = -*position;
        *velocity = -*velocity;
    } else if *position > limit {
        *position = limit - (*position - limit);
        *velocity = -*velocity;
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let depth = n as f64 / 50.0;
    let mut random = SplitMix64(42);
    let mut aircraft: Vec<Aircraft> = (0..n)
        .map(|_| Aircraft {
            position: Vector {
                x: random.uniform() * WIDTH,
                y: random.uniform() * depth,
                z: random.uniform() * HEIGHT,
            },
            velocity: Vector {
                x: random.uniform() * 2.0 - 1.0,
                y: random.uniform() * 2.0 - 1.0,
                z: random.uniform() * 0.2 - 0.1,
            },
        })
        .collect();

    let (mut entries, mut pairs, mut collisions) = (0, 0, 0);
    for _ in 0..FRAMES {
        let motions: Vec<Motion> = aircraft
            .iter_mut()
            .map(|a| {
                let from = a.position;
                fly(&mut a.position.x, &mut a.velocity.x, WIDTH);
                fly(&mut a.position.y, &mut a.velocity.y, depth);
                fly(&mut a.position.z, &mut a.velocity.z, HEIGHT);
                Motion {
                    from,
                    to: a.position,
                }
            })
            .collect();

        let mut voxels: HashMap<(i64, i64), Vec<usize>> = HashMap::new();
        for (i, m) in motions.iter().enumerate() {
            let x0 = ((m.from.x.min(m.to.x) - 0.5) / 2.0).floor() as i64;
            let x1 = ((m.from.x.max(m.to.x) + 0.5) / 2.0).floor() as i64;
            let y0 = ((m.from.y.min(m.to.y) - 0.5) / 2.0).floor() as i64;
            let y1 = ((m.from.y.max(m.to.y) + 0.5) / 2.0).floor() as i64;
            for x in x0..=x1 {
                for y in y0..=y1 {
                    if m.touches(x, y) {
                        voxels.entry((x, y)).or_default().push(i);
                    }
                }
            }
        }

        for group in voxels.values() {
            entries += group.len();
            for (i, &a) in group.iter().enumerate() {
                for &b in &group[i + 1..] {
                    pairs += 1;
                    if motions[a].collides(&motions[b]) {
                        collisions += 1;
                    }
                }
            }
        }
    }
    println!("{entries} {pairs} {collisions}");
}
