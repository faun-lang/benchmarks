// Fasta, after the benchmarks game's simple C program by Drake Diedrich:
// a byte at a time, a linear lookup per random base.
import std;
import os;

let IM: u32 = 139968;
let IA: u32 = 3877;
let IC: u32 = 29573;
var seed: u32 = 42;

fn fasta_rand(max: f64) -> f64 {
    seed = (seed * IA + IC) % IM;
    return max * seed / IM;
}

let ALU = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

let IUB = "acgtBDHKMNRSVWY";
let IUB_P: f64[15] = [0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02];

let HOMO_SAPIENS = "acgt";
let HOMO_SAPIENS_P: f64[4] = [0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008];

let LINE_LENGTH = 60;

// Written out in blocks, as stdio would.
fn put(out: u8[>..]&, c: u8) {
    out.push(c);
    if out.len >= 65536 { write_stdout(out); out.clear(); }
}

fn repeat_fasta(out: u8[>..]&, seq: u8[:], n: i64) {
    for i in n {
        put(out, seq[i % seq.len]);
        if i % LINE_LENGTH == LINE_LENGTH - 1 { put(out, '\n'); }
    }
    if n % LINE_LENGTH != 0 { put(out, '\n'); }
}

fn random_fasta(out: u8[>..]&, symbols: u8[:], probability: f64[:], n: i64) {
    for i in n {
        var v = fasta_rand(1.0);
        var j = 0;
        while j < symbols.len - 1 {
            v -= probability[j];
            if v < 0.0 { break; }
            j++;
        }
        put(out, symbols[j]);
        if i % LINE_LENGTH == LINE_LENGTH - 1 { put(out, '\n'); }
    }
    if n % LINE_LENGTH != 0 { put(out, '\n'); }
}

fn main() {
    let given = args();
    var n = 1000;
    if given.len > 1 { let parsed, ok = parse_int(given[1]); if ok { n = parsed; } }
    var out: u8[>..] = [];
    out.append(">ONE Homo sapiens alu\n");
    repeat_fasta(out, ALU, n * 2);
    out.append(">TWO IUB ambiguity codes\n");
    random_fasta(out, IUB, IUB_P, n * 3);
    out.append(">THREE Homo sapiens frequency\n");
    random_fasta(out, HOMO_SAPIENS, HOMO_SAPIENS_P, n * 5);
    write_stdout(out);
}
