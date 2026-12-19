// Blur: soften a square image of bytes 64 times, each pixel with the eight around it.
import std;
import os;

fn blur(n: i64, from: u8[:], to: u8[:]) {
    for y in 1..n - 1 {
        for x in 1..n - 1 {
            let i = y * n + x;
            let sum = from[i - n - 1] as i64 + 2 * from[i - n] as i64 + from[i - n + 1] as i64
                + 2 * from[i - 1] as i64 + 4 * from[i] as i64 + 2 * from[i + 1] as i64
                + from[i + n - 1] as i64 + 2 * from[i + n] as i64 + from[i + n + 1] as i64;
            to[i] = (sum / 16) as! u8;
        }
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: blur N"); }
    var a: u8[>..] = [];
    var b: u8[>..] = [];
    var random: u64 = 12345;
    for i in n * n {
        random ^= random << 13;
        random ^= random >> 7;
        random ^= random << 17;
        a.push((random % 256) as! u8);
        b.push(0);
    }
    for pass in 32 {
        blur(n, a, b);
        blur(n, b, a);
    }
    var total = 0;
    for pixel in a { total += pixel; }
    print(total);
}
