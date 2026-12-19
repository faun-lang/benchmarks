// SHA-256: hash 32 zero bytes, then hash the digest again and again.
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

fn compress(state: u32[8]&, chunk: u8[:]) {
    var w: u32[64] = [0; 64];
    for i in 16 {
        w[i] = (chunk[4 * i] as u32) << 24 | (chunk[4 * i + 1] as u32) << 16
            | (chunk[4 * i + 2] as u32) << 8 | chunk[4 * i + 3];
    }
    for i in 16..64 {
        let s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ w[i - 15] >> 3;
        let s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ w[i - 2] >> 10;
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }

    var a = state[0]; var b = state[1]; var c = state[2]; var d = state[3];
    var e = state[4]; var f = state[5]; var g = state[6]; var h = state[7];
    for i in 64 {
        let s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        let choice = (e & f) ^ (~e & g);
        let t1 = h + s1 + choice + K[i] + w[i];
        let s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        let majority = (a & b) ^ (a & c) ^ (b & c);
        h = g;
        g = f;
        f = e;
        e = d + t1;
        d = c;
        c = b;
        b = a;
        a = t1 + s0 + majority;
    }
    state[0] += a; state[1] += b; state[2] += c; state[3] += d;
    state[4] += e; state[5] += f; state[6] += g; state[7] += h;
}

fn sha256(message: u8[:]) -> u8[32] {
    var state: u32[8] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19];
    let whole = message.len / 64 * 64;
    var at = 0;
    while at < whole {
        compress(state, message[at..at + 64]);
        at += 64;
    }

    // The rest of the message, a one bit, zeros, and the length in bits.
    var tail: u8[128] = [0; 128];
    let rest = message.len - whole;
    for i in rest { tail[i] = message[whole + i]; }
    tail[rest] = 0x80;
    let end = if rest < 56 { 64 } else { 128 };
    let bits = (message.len * 8) as u64;
    for i in 8 { tail[end - 1 - i] = (bits >> (8 * i)) as! u8; }
    compress(state, tail[0..64]);
    if end == 128 { compress(state, tail[64..128]); }

    var digest: u8[32] = [0; 32];
    for i in 32 { digest[i] = (state[i / 4] >> (24 - 8 * (i % 4))) as! u8; }
    return digest;
}

fn main() {
    let hashes, ok = parse_int(args()[1]);
    guard ok else { abort("usage: sha256 HASHES"); }
    var digest: u8[32] = [0; 32];
    for i in hashes { digest = sha256(digest); }
    var hex: u8[>..] = [];
    for byte in digest { format_uint(hex, byte, 16, 2, '0'); }
    print(hex);
}
