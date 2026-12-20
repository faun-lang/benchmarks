// Regex NFA: match generated log lines against a regular expression by stepping a Thompson NFA's set of states over each byte.

#[derive(Clone, Copy)]
enum Inst {
    Range(u8, u8),
    Split(usize, usize),
    Jump(usize),
    Match,
}

use Inst::*;

// .*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+
#[rustfmt::skip]
const PROGRAM: [Inst; 29] = [
    Split(1, 3), Range(0, 255), Jump(0),
    Split(4, 8), Range(b'e', b'e'), Range(b'r', b'r'), Range(b'r', b'r'), Jump(12),
    Range(b'w', b'w'), Range(b'a', b'a'), Range(b'r', b'r'), Range(b'n', b'n'),
    Range(b'0', b'9'), Split(12, 14),
    Range(b':', b':'),
    Range(b'a', b'z'), Split(15, 17),
    Split(18, 21), Range(b'd', b'd'), Range(b'x', b'x'), Jump(23), Range(b'v', b'v'), Range(b'k', b'k'),
    Split(24, 26), Range(b'0', b'9'), Jump(27), Range(b'a', b'f'), Split(23, 28),
    Match,
];

const ENTRIES: [&[u8]; 8] = [
    b"err42:shddx3f",
    b"warn7:qvk0a",
    b"err:shddx3f",
    b"note42:shddx3f",
    b"warn13_shddx3f",
    b"err5:shdgl3f",
    b"warn99:vk",
    b"err1:abvkf",
];

/// Adds state `s` to the set, following splits and jumps.
fn add(set: &mut Vec<usize>, s: usize) {
    match PROGRAM[s] {
        Split(a, b) => {
            add(set, a);
            add(set, b);
        }
        Jump(a) => add(set, a),
        _ => {
            if !set.contains(&s) {
                set.push(s);
            }
        }
    }
}

fn matches(line: &[u8]) -> bool {
    let mut current = Vec::new();
    let mut next = Vec::new();
    add(&mut current, 0);
    for &byte in line {
        for &s in &current {
            match PROGRAM[s] {
                Match => return true,
                Range(low, high) if (low..=high).contains(&byte) => add(&mut next, s + 1),
                _ => {}
            }
        }
        std::mem::swap(&mut current, &mut next);
        next.clear();
    }
    current.iter().any(|&s| matches!(PROGRAM[s], Match))
}

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

fn main() {
    let lines: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let (mut state, mut matched, mut sum) = (0, 0, 0);
    let mut line = [0u8; 64];
    for n in 0..lines {
        let r = next_random(&mut state);
        for (i, byte) in line.iter_mut().enumerate() {
            *byte = b'a' + (r.wrapping_add(7 * i as u64) % 26) as u8;
        }
        let entry = ENTRIES[(r >> 8 & 7) as usize];
        let at = (r >> 16) as usize % 32;
        line[at..at + entry.len()].copy_from_slice(entry);
        if matches(&line) {
            matched += 1;
            sum += n;
        }
    }
    println!("{matched} {sum}");
}
