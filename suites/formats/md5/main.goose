// MD5 of standard input, read in pieces and printed in hex as md5sum does.
// A partial block waits in `tail` between reads.
import std;
import os;

struct Md5 { h: u32[4], bytes: u64, tail: u8[64] }

let CONSTANTS: u32[64] = [
    0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
    0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be, 0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
    0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
    0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
    0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c, 0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
    0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
    0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
    0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1, 0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391,
];
let ROTATIONS: i64[16] = [7, 12, 17, 22, 5, 9, 14, 20, 4, 11, 16, 23, 6, 10, 15, 21];

fn compress(m: Md5&, chunk: u8[:]) {
    var x: u32[16] = [0; 16];
    for j in 16 {
        x[j] = chunk[4 * j] as u32 | (chunk[4 * j + 1] as u32) << 8 |
               (chunk[4 * j + 2] as u32) << 16 | (chunk[4 * j + 3] as u32) << 24;
    }
    var a = m.h[0];
    var b = m.h[1];
    var c = m.h[2];
    var d = m.h[3];
    for i in 64 {
        var f: u32 = 0;
        var g = 0;
        if i < 16 { f = (b & c) | (~b & d); g = i; }
        else if i < 32 { f = (d & b) | (~d & c); g = (5 * i + 1) % 16; }
        else if i < 48 { f = b ^ c ^ d; g = (3 * i + 5) % 16; }
        else { f = c ^ (b | ~d); g = (7 * i) % 16; }
        let sum = a + f + CONSTANTS[i] + x[g];
        a = d;
        d = c;
        c = b;
        b += rotl(sum, ROTATIONS[i / 16 * 4 + i % 4]);
    }
    m.h[0] += a;
    m.h[1] += b;
    m.h[2] += c;
    m.h[3] += d;
}

fn update(m: Md5&, data: u8[:]) {
    var p = data;
    let used = (m.bytes % 64) as i64;
    m.bytes += p.len as u64;
    if used > 0 {
        let take = min(p.len, 64 - used);
        m.tail[used..used + take].copy_from(p[..take]);
        if used + take < 64 { return; }
        compress(m, m.tail);
        p = p[take..];
    }
    while p.len >= 64 {
        compress(m, p[..64]);
        p = p[64..];
    }
    m.tail[..p.len].copy_from(p);
}

fn finish(m: Md5&, out: u8[>..]&) {
    var used = (m.bytes % 64) as i64;
    m.tail[used] = 0x80;
    used++;
    if used > 56 {
        fill(m.tail[used..], 0);
        compress(m, m.tail);
        used = 0;
    }
    fill(m.tail[used..56], 0);
    let bits = m.bytes * 8;
    for i in 8 { m.tail[56 + i] = (bits >> (8 * i)) as! u8; }
    compress(m, m.tail);
    for i in 16 { format_uint(out, ((m.h[i / 4] >> (8 * (i % 4))) & 255) as u64, 16, 2, '0'); }
    out.push('\n');
}

fn main() {
    var m = Md5 { h: [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476], bytes: 0, tail: [0; 64] };
    var input: u8[>..] = [];
    while read_stdin(input, 65536) {
        update(m, input);
        input.clear();
    }
    var line: u8[>..] = [];
    finish(m, line);
    write_stdout(line);
}
