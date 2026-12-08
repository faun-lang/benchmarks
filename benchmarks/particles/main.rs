// Particles: move N particles under gravity for 200 steps, bouncing them
// off the floor. The arithmetic is exact, so every language agrees.
// After Goose's bench/rust/particles.rs (Apache-2.0), changed to take its
// size as an argument.

use std::ops::Add;

const STEPS: i64 = 200;

#[derive(Clone, Copy)]
struct F3 {
    x: f32,
    y: f32,
    z: f32,
}

impl Add for F3 {
    type Output = F3;
    fn add(self, o: F3) -> F3 {
        F3 {
            x: self.x + o.x,
            y: self.y + o.y,
            z: self.z + o.z,
        }
    }
}

#[derive(Clone, Copy)]
struct P {
    pos: F3,
    vel: F3,
}

const G: F3 = F3 {
    x: 0.0,
    y: -0.0625,
    z: 0.0,
};

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

fn main() {
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: particles PARTICLES");
    let mut r: u64 = 12345;
    let mut ps: Vec<P> = Vec::with_capacity(n as usize);
    for _ in 0..n {
        r = xs_next(r);
        ps.push(P {
            pos: F3 {
                x: xs_mod(r, 1024) as f32,
                y: xs_mod(r >> 12, 1024) as f32,
                z: xs_mod(r >> 24, 1024) as f32,
            },
            vel: F3 {
                x: (xs_mod(r >> 36, 256) - 128) as f32 / 16.0,
                y: (xs_mod(r >> 44, 256) - 128) as f32 / 16.0,
                z: (xs_mod(r >> 52, 256) - 128) as f32 / 16.0,
            },
        });
    }
    for _ in 0..STEPS {
        for p in ps.iter_mut() {
            p.vel = p.vel + G;
            p.pos = p.pos + p.vel;
            if p.pos.y < 0.0 {
                p.pos.y = -p.pos.y;
                p.vel.y = -(p.vel.y * 0.5);
            }
        }
    }
    let mut total: i64 = 0;
    for p in &ps {
        total += (p.pos.x * 16.0) as i64 + (p.pos.y * 16.0) as i64 + (p.pos.z * 16.0) as i64;
    }
    println!("{}", n);
    println!("{}", total);
}
