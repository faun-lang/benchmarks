// Dynamic dispatch: send numbers through stages known only at run time.
import std;
import os;

// A stage is one of a known set of kinds; a case function picks its code.
enum Stage {
    Add { n: u64 },
    Multiply { n: u64 },
    Xor { n: u64 },
    Remainder { n: u64 },
}

fn apply(s: Stage.Add, value: u64) -> u64 { value + s.n }
fn apply(s: Stage.Multiply, value: u64) -> u64 { value * s.n }
fn apply(s: Stage.Xor, value: u64) -> u64 { value ^ s.n }
fn apply(s: Stage.Remainder, value: u64) -> u64 { value % s.n }

fn parse(line: u8[:]) -> Stage {
    let name, number, found = split_once(line, ' ');
    let n, ok = parse_uint(number);
    guard found && ok else { abort(str("malformed stage: ", line)); }
    if name == "add" { return Stage.Add { n: n }; }
    if name == "multiply" { return Stage.Multiply { n: n }; }
    if name == "xor" { return Stage.Xor { n: n }; }
    if name == "remainder" { return Stage.Remainder { n: n }; }
    abort(str("unknown stage: ", name));
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: dynamic-dispatch COUNT < STAGES"); }
    let count, ok = parse_uint(given[1]);
    guard ok else { abort("usage: dynamic-dispatch COUNT < STAGES"); }
    var stages: Stage[>..] = [];
    var line: u8[>..] = [];
    while read_line(line) {
        if line.len > 0 { stages.push(parse(line)); }
        line.clear();
    }
    var sum: u64 = 0;
    for number: u64 in 0..count {
        var value = number;
        for s in stages { value = apply(s, value); }
        sum += value;
    }
    print(sum);
}
