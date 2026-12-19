// Regex NFA: match generated log lines against `.*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+` by stepping a Thompson NFA's set of states over each byte, and count the lines that match.
// hbench's benchmarks/15_regex_nfa/bench.rs (BSD-3-Clause), changed to take its size as its argument and to spell `gen` as `r#gen`, since edition 2024 reserves the word.
const OP_CHAR: u8 = 0;
const OP_RANGE: u8 = 1;
const OP_ANY: u8 = 2;
const OP_SPLIT: u8 = 3;
const OP_JMP: u8 = 4;
const OP_MATCH: u8 = 5;

#[derive(Clone, Copy)]
struct Inst {
    op: u8,
    c1: u8,
    c2: u8,
    x: u16,
    y: u16,
}

const PROG: [Inst; 29] = [
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 3,
        y: 1,
    },
    Inst {
        op: OP_ANY,
        c1: 0,
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_JMP,
        c1: 0,
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 4,
        y: 8,
    },
    Inst {
        op: OP_CHAR,
        c1: b'e',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'r',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'r',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_JMP,
        c1: 0,
        c2: 0,
        x: 12,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'w',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'a',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'r',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'n',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_RANGE,
        c1: b'0',
        c2: b'9',
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 12,
        y: 14,
    },
    Inst {
        op: OP_CHAR,
        c1: b':',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_RANGE,
        c1: b'a',
        c2: b'z',
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 15,
        y: 17,
    },
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 18,
        y: 21,
    },
    Inst {
        op: OP_CHAR,
        c1: b'd',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'x',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_JMP,
        c1: 0,
        c2: 0,
        x: 23,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'v',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_CHAR,
        c1: b'k',
        c2: 0,
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 24,
        y: 26,
    },
    Inst {
        op: OP_RANGE,
        c1: b'0',
        c2: b'9',
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_JMP,
        c1: 0,
        c2: 0,
        x: 27,
        y: 0,
    },
    Inst {
        op: OP_RANGE,
        c1: b'a',
        c2: b'f',
        x: 0,
        y: 0,
    },
    Inst {
        op: OP_SPLIT,
        c1: 0,
        c2: 0,
        x: 23,
        y: 28,
    },
    Inst {
        op: OP_MATCH,
        c1: 0,
        c2: 0,
        x: 0,
        y: 0,
    },
];

const NUM_STATES: usize = 29;
const LINE_LEN: usize = 64;

#[inline]
fn add_state(
    list: &mut [u16; NUM_STATES],
    len: &mut usize,
    visited: &mut [u32; NUM_STATES],
    r#gen: u32,
    pc: u16,
) {
    let mut stack = [0u16; 64];
    let mut sp = 0usize;
    stack[sp] = pc;
    sp += 1;
    while sp > 0 {
        sp -= 1;
        let s = stack[sp] as usize;
        if visited[s] == r#gen {
            continue;
        }
        visited[s] = r#gen;
        let op = PROG[s].op;
        if op == OP_SPLIT {
            stack[sp] = PROG[s].y;
            sp += 1;
            stack[sp] = PROG[s].x;
            sp += 1;
        } else if op == OP_JMP {
            stack[sp] = PROG[s].x;
            sp += 1;
        } else {
            list[*len] = s as u16;
            *len += 1;
        }
    }
}

fn nfa_match(line: &[u8; LINE_LEN], visited: &mut [u32; NUM_STATES], gen_io: &mut u32) -> bool {
    let mut cur = [0u16; NUM_STATES];
    let mut nxt = [0u16; NUM_STATES];
    let mut cur_len = 0usize;
    *gen_io = gen_io.wrapping_add(1);
    let mut r#gen = *gen_io;
    add_state(&mut cur, &mut cur_len, visited, r#gen, 0);

    for &ch in line {
        let mut nxt_len = 0usize;
        *gen_io = gen_io.wrapping_add(1);
        r#gen = *gen_io;
        for k in 0..cur_len {
            let s = cur[k] as usize;
            let inst = PROG[s];
            match inst.op {
                OP_MATCH => return true,
                OP_CHAR => {
                    if ch == inst.c1 {
                        add_state(&mut nxt, &mut nxt_len, visited, r#gen, (s + 1) as u16);
                    }
                }
                OP_RANGE => {
                    if ch >= inst.c1 && ch <= inst.c2 {
                        add_state(&mut nxt, &mut nxt_len, visited, r#gen, (s + 1) as u16);
                    }
                }
                OP_ANY => {
                    add_state(&mut nxt, &mut nxt_len, visited, r#gen, (s + 1) as u16);
                }
                _ => {}
            }
        }
        cur_len = nxt_len;
        cur[..cur_len].copy_from_slice(&nxt[..cur_len]);
        if cur_len == 0 {
            return false;
        }
    }

    for k in 0..cur_len {
        if PROG[cur[k] as usize].op == OP_MATCH {
            return true;
        }
    }
    false
}

#[inline]
fn splitmix64(st: &mut u64) -> u64 {
    *st = st.wrapping_add(0x9E3779B97F4A7C15);
    let mut z = *st;
    z = (z ^ (z >> 30)).wrapping_mul(0xBF58476D1CE4E5B9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94D049BB133111EB);
    z ^ (z >> 31)
}

fn main() {
    let num_lines = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or(400_000u32);
    let mut line = [0u8; LINE_LEN];
    let mut visited = [0u32; NUM_STATES];
    let mut r#gen = 0u32;
    let mut rng: u64 = 0xCAFEBABE12345678;
    let mut matches: u64 = 0;
    let mut checksum: u64 = 14695981039346656037;
    let hex = b"0123456789abcdef";

    for idx in 0..num_lines {
        let r0 = splitmix64(&mut rng);
        let r1 = splitmix64(&mut rng);
        for i in 0..LINE_LEN {
            line[i] = b'a' + (r0.wrapping_add((i as u64) * 7).wrapping_add(idx as u64) % 26) as u8;
        }

        let mut pos = (r0 & 31) as usize;
        let kind = ((r0 >> 8) & 7) as u32;
        if kind < 5 {
            if (kind & 1) == 0 {
                line[pos] = b'e';
                line[pos + 1] = b'r';
                line[pos + 2] = b'r';
                pos += 3;
            } else {
                line[pos] = b'w';
                line[pos + 1] = b'a';
                line[pos + 2] = b'r';
                line[pos + 3] = b'n';
                pos += 4;
            }
            line[pos] = b'0' + (r1 % 10) as u8;
            pos += 1;
            line[pos] = b'0' + ((r1 >> 4) % 10) as u8;
            pos += 1;
            line[pos] = if kind == 4 { b'_' } else { b':' };
            pos += 1;
            line[pos] = b's';
            line[pos + 1] = b'h';
            line[pos + 2] = b'd';
            pos += 3;
            if (r1 & 3) == 0 {
                line[pos] = b'd';
                line[pos + 1] = b'x';
                pos += 2;
            } else if (r1 & 3) == 1 {
                line[pos] = b'v';
                line[pos + 1] = b'k';
                pos += 2;
            } else {
                line[pos] = b'g';
                line[pos + 1] = b'l';
                pos += 2;
            }
            line[pos] = hex[((r1 >> 8) & 15) as usize];
            pos += 1;
            line[pos] = hex[((r1 >> 12) & 15) as usize];
        }

        if nfa_match(&line, &mut visited, &mut r#gen) {
            matches += 1;
            checksum = (checksum ^ (idx as u64)).wrapping_mul(1099511628211);
        }
    }

    println!("RESULT={}:{}", matches, checksum);
}
