import std;
import os;

fn fizzbuzz(out: u8[>..]&, n: i64) {
    if n % 15 == 0 { out.append("FizzBuzz"); }
    else if n % 3 == 0 { out.append("Fizz"); }
    else if n % 5 == 0 { out.append("Buzz"); }
    else { format(out, n); }
    out.push('\n');
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: fizzbuzz LAST"); }
    let last, ok = parse_int(given[1]);
    guard ok else { abort("usage: fizzbuzz LAST"); }
    // Written out in blocks, as a buffered writer would.
    var out: u8[>..] = [];
    for n in 1..last + 1 {
        fizzbuzz(out, n);
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
