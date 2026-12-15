// The SHA-256 of standard input, as FIPS 180-4 gives it, read in pieces and
// printed as 64 lowercase hex digits. A partial block waits between reads.
import std;
import os;

let K: u32[64] = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

// One 64-byte block mixed into the state.
fn compress(h: u32[8]&, chunk: u8[:]) {
    var w: u32[64] = [0; 64];
    for t in 16 {
        w[t] = (chunk[4 * t] as u32) << 24 | (chunk[4 * t + 1] as u32) << 16 |
               (chunk[4 * t + 2] as u32) << 8 | chunk[4 * t + 3] as u32;
    }
    for t in 16..64 {
        w[t] = (rotr(w[t - 2], 17) ^ rotr(w[t - 2], 19) ^ (w[t - 2] >> 10)) + w[t - 7] +
               (rotr(w[t - 15], 7) ^ rotr(w[t - 15], 18) ^ (w[t - 15] >> 3)) + w[t - 16];
    }
    var a = h[0]; var b = h[1]; var c = h[2]; var d = h[3];
    var e = h[4]; var f = h[5]; var g = h[6]; var hh = h[7];
    for t in 64 {
        let t1 = hh + (rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)) + ((e & f) ^ (~e & g)) + K[t] + w[t];
        let t2 = (rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
        hh = g; g = f; f = e; e = d + t1;
        d = c; c = b; b = a; a = t1 + t2;
    }
    h[0] += a; h[1] += b; h[2] += c; h[3] += d;
    h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
}

fn main() {
    var h: u32[8] = [
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    ];
    var length: u64 = 0;
    var held: u8[>..] = [];
    loop {
        let before = held.len;
        guard read_stdin(held, 4096) else { break; }
        length += (held.len - before) as u64;
        var at = 0;
        while at + 64 <= held.len { compress(h, held[at..at + 64]); at += 64; }
        let rest = held.len - at;
        held[..rest].move_from(held[at..]);
        held.resize(rest);
    }
    // A one bit, noughts, and the length in bits, to whole blocks.
    held.push(0x80);
    while held.len % 64 != 56 { held.push(0); }
    let bits = length * 8;
    for i in 8 { held.push((bits >> (56 - 8 * i)) as! u8); }
    var at = 0;
    while at < held.len { compress(h, held[at..at + 64]); at += 64; }
    var line: u8[>..] = [];
    for word in h { format_uint(line, word, 16, 8, '0'); }
    line.push('\n');
    write_stdout(line);
}
