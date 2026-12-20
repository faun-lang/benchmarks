// Particles: drop particles under gravity, bouncing each off the floor.

const STEPS: usize = 1000;

struct Particle {
    x: f64,
    y: f64,
    z: f64,
    vx: f64,
    vy: f64,
    vz: f64,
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
}

fn speed(bits: u64) -> f64 {
    ((bits & 255) as f64 - 128.0) / 16.0
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = SplitMix64(42);
    let mut particles: Vec<Particle> = (0..n)
        .map(|_| {
            let r = random.next();
            Particle {
                x: (r & 1023) as f64,
                y: (r >> 10 & 1023) as f64,
                z: (r >> 20 & 1023) as f64,
                vx: speed(r >> 30),
                vy: speed(r >> 38),
                vz: speed(r >> 46),
            }
        })
        .collect();

    for _ in 0..STEPS {
        for p in &mut particles {
            p.vy -= 0.0625;
            p.x += p.vx;
            p.y += p.vy;
            p.z += p.vz;
            if p.y < 0.0 {
                p.y = -p.y;
                p.vy = -p.vy;
            }
        }
    }

    let (mut places, mut speeds) = (0, 0);
    for p in &particles {
        places += (p.x * 16.0) as i64 + (p.y * 16.0) as i64 + (p.z * 16.0) as i64;
        speeds += (p.vx * 16.0) as i64 + (p.vy * 16.0) as i64 + (p.vz * 16.0) as i64;
    }
    println!("{places} {speeds}");
}
