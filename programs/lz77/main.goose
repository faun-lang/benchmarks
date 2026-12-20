// LZ77: compress generated log text, finding matches through a hash table, decompress it, and check the round trip.
import std;
import os;

let PHRASE = "GET /api/v2/frame?engine=bitters&pass=deferred&page=";

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Lines of the phrase and a digit, and now and then eight bytes of noise.
fn generate(text: u8[>..]&, length: i64) {
    var state: u64 = 0;
    while text.len < length {
        let r = next_random(state);
        if r % 4 != 0 {
            text.append(PHRASE);
            text.push('0' + (r / 4 % 10) as u8);
            text.push('\n');
        } else {
            for i in 8 { text.push((r >> (8 * i)) as! u8); }
        }
    }
    text.resize(length, 0);
}

fn hash(text: u8[:], at: i64) -> i64 {
    let word = text[at] | (text[at + 1] as u32) << 8 | (text[at + 2] as u32) << 16 | (text[at + 3] as u32) << 24;
    return word * 2654435761 >> 16;
}

// Runs of up to 128 literal bytes, each after its length less one.
fn put_literals(out: u8[>..]&, literals: u8[:]) {
    var start = 0;
    while start < literals.len {
        let run = min(literals.len - start, 128);
        out.push((run - 1) as u8);
        out.append(literals[start..start + run]);
        start += run;
    }
}

// A match is 128 plus its length less 4, then its distance back, low byte first.
fn compress(text: u8[:], out: u8[>..]&) {
    var last: u32[>..] = [];
    last.resize(65536, 0);
    var start = 0;
    var at = 0;
    while at + 4 <= text.len {
        let h = hash(text, at);
        let candidate = last[h] as i64;
        last[h] = at as u32;
        let distance = at - candidate;
        var length = 0;
        if distance > 0 && distance < 65536 {
            while length < 131 && at + length < text.len && text[candidate + length] == text[at + length] { length++; }
        }
        if length < 4 {
            at++;
            continue;
        }
        put_literals(out, text[start..at]);
        out.push((128 + length - 4) as u8);
        out.push((distance & 255) as u8);
        out.push((distance >> 8) as u8);
        at += length;
        start = at;
    }
    put_literals(out, text[start..text.len]);
}

fn decompress(input: u8[:], out: u8[>..]&) {
    var at = 0;
    while at < input.len {
        let tag = input[at] as i64;
        if tag < 128 {
            out.append(input[at + 1..at + tag + 2]);
            at += tag + 2;
        } else {
            let distance = input[at + 1] | (input[at + 2] as i64) << 8;
            // Byte by byte, since a match may overlap what it copies.
            for i in tag - 128 + 4 { out.push(out[out.len - distance]); }
            at += 3;
        }
    }
}

fn main() {
    let mib, ok = parse_int(args()[1]);
    guard ok else { abort("usage: lz77 MEBIBYTES"); }
    var text: u8[>..] = [];
    generate(text, mib << 20);
    var compressed: u8[>..] = [];
    compress(text, compressed);
    var restored: u8[>..] = [];
    decompress(compressed, restored);
    if restored != text { abort("the round trip changed the text"); }
    print(compressed.len);
}
