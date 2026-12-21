// Echo: mix a byte signal with a delayed copy of itself 64 times.
import std;
import os;

fn echo(n: i64, signal: u8[:], output: u8[:]) {
    for i in n {
        if i < 4096 {
            output[i] = signal[i];
        } else {
            let sum = signal[i] as i64 + signal[i - 4096] as i64;
            output[i] = (sum / 2) as! u8;
        }
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: echo N"); }
    var a: u8[>..] = [];
    var b: u8[>..] = [];
    var state: u64 = 12345;
    for i in n {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        a.push((state % 256) as! u8);
        b.push(0);
    }
    for i in 32 {
        echo(n, a, b);
        echo(n, b, a);
    }
    var total = 0;
    for sample in a { total += sample; }
    print(total);
}
