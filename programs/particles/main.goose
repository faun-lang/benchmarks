// Particles: drop particles under gravity, bouncing each off the floor.
import std;
import os;

let STEPS = 1000;

struct Particle { x: f64, y: f64, z: f64, vx: f64, vy: f64, vz: f64 }

var state: u64 = 42;

// SplitMix64.
fn next() -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn speed(bits: u64) -> f64 {
    return ((bits & 255) as f64 - 128.0) / 16.0;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: particles N"); }
    var particles: Particle[>..] = [];
    for i in n {
        let r = next();
        particles.push(Particle {
            x: (r & 1023) as f64, y: (r >> 10 & 1023) as f64, z: (r >> 20 & 1023) as f64,
            vx: speed(r >> 30), vy: speed(r >> 38), vz: speed(r >> 46),
        });
    }

    for step in STEPS {
        for &p in particles {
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

    var places = 0;
    var speeds = 0;
    for p in particles {
        places += (p.x * 16.0) as i64 + (p.y * 16.0) as i64 + (p.z * 16.0) as i64;
        speeds += (p.vx * 16.0) as i64 + (p.vy * 16.0) as i64 + (p.vz * 16.0) as i64;
    }
    print(places, " ", speeds);
}
