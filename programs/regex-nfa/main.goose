// Regex NFA: match generated log lines against a regular expression by stepping a Thompson NFA's set of states over each byte.
import std;
import os;

let RANGE = 0;
let SPLIT = 1;
let JUMP = 2;
let MATCH = 3;

struct Inst { op: i64, a: i64, b: i64 }

// .*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+
let PROGRAM: Inst[29] = [
    Inst { SPLIT, 1, 3 }, Inst { RANGE, 0, 255 }, Inst { JUMP, 0, 0 },
    Inst { SPLIT, 4, 8 }, Inst { RANGE, 'e', 'e' }, Inst { RANGE, 'r', 'r' }, Inst { RANGE, 'r', 'r' }, Inst { JUMP, 12, 0 },
    Inst { RANGE, 'w', 'w' }, Inst { RANGE, 'a', 'a' }, Inst { RANGE, 'r', 'r' }, Inst { RANGE, 'n', 'n' },
    Inst { RANGE, '0', '9' }, Inst { SPLIT, 12, 14 },
    Inst { RANGE, ':', ':' },
    Inst { RANGE, 'a', 'z' }, Inst { SPLIT, 15, 17 },
    Inst { SPLIT, 18, 21 }, Inst { RANGE, 'd', 'd' }, Inst { RANGE, 'x', 'x' }, Inst { JUMP, 23, 0 }, Inst { RANGE, 'v', 'v' }, Inst { RANGE, 'k', 'k' },
    Inst { SPLIT, 24, 26 }, Inst { RANGE, '0', '9' }, Inst { JUMP, 27, 0 }, Inst { RANGE, 'a', 'f' }, Inst { SPLIT, 23, 28 },
    Inst { MATCH, 0, 0 },
];

let ENTRIES = [
    "err42:shddx3f", "warn7:qvk0a", "err:shddx3f", "note42:shddx3f",
    "warn13_shddx3f", "err5:shdgl3f", "warn99:vk", "err1:abvkf",
];

// Adds state `s` to the set, following splits and jumps.
recursive fn add(set: i64[..29]&, s: i64) {
    let inst = PROGRAM[s];
    if inst.op == SPLIT {
        add(set, inst.a);
        add(set, inst.b);
    } else if inst.op == JUMP {
        add(set, inst.a);
    } else if !contains(set, s) {
        set.push(s);
    }
}

fn matches(line: u8[:]) -> bool {
    var current: i64[..29] = [];
    add(current, 0);
    for byte in line {
        var next: i64[..29] = [];
        for s in current {
            let inst = PROGRAM[s];
            if inst.op == MATCH { return true; }
            if byte >= inst.a && byte <= inst.b { add(next, s + 1); }
        }
        current = next;
    }
    return any(current) { PROGRAM[it].op == MATCH };
}

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let lines, ok = parse_int(args()[1]);
    guard ok else { abort("usage: regex-nfa LINES"); }
    var state: u64 = 0;
    var matched = 0;
    var sum = 0;
    var line: u8[64] = [0; 64];
    for n in lines {
        let r = next_random(state);
        for i in 64 { line[i] = 'a' + ((r + 7 * i as u64) % 26) as u8; }
        let at = ((r >> 16) % 32) as i64;
        for byte, i in ENTRIES[(r >> 8 & 7) as i64] { line[at + i] = byte; }
        if matches(line) {
            matched++;
            sum += n;
        }
    }
    print(matched, " ", sum);
}
