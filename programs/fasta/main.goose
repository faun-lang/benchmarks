// Fasta: write a repeated DNA sequence and two random ones, sixty bases to a line.
import std;
import os;

let ALU = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

let IUB = "acgtBDHKMNRSVWY";
let IUB_PROBABILITIES: f64[15] = [0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02];

let HOMO_SAPIENS = "acgt";
let HOMO_SAPIENS_PROBABILITIES: f64[4] = [0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008];

var seed: i64 = 42;

fn random_fraction() -> f64 {
    seed = (seed * 3877 + 29573) % 139968;
    return seed as f64 / 139968.0;
}

fn pick(bases: u8[:], probabilities: f64[:], start: f64) -> u8 {
    var fraction = start;
    for i in bases.len - 1 {
        fraction -= probabilities[i];
        if fraction < 0.0 { return bases[i]; }
    }
    return bases[bases.len - 1];
}

// Output goes out in blocks, as a buffered writer's would.
fn put(out: u8[>..]&, byte: u8) {
    out.push(byte);
    if out.len >= 65536 { write_stdout(out); out.clear(); }
}

fn repeat(out: u8[>..]&, sequence: u8[:], n: i64) {
    for i in n {
        put(out, sequence[i % sequence.len]);
        if i % 60 == 59 { put(out, '\n'); }
    }
    if n % 60 != 0 { put(out, '\n'); }
}

fn random_bases(out: u8[>..]&, bases: u8[:], probabilities: f64[:], n: i64) {
    for i in n {
        put(out, pick(bases, probabilities, random_fraction()));
        if i % 60 == 59 { put(out, '\n'); }
    }
    if n % 60 != 0 { put(out, '\n'); }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: fasta N"); }
    var out: u8[>..] = [];
    out.append(">ONE Homo sapiens alu\n");
    repeat(out, ALU, 2 * n);
    out.append(">TWO IUB ambiguity codes\n");
    random_bases(out, IUB, IUB_PROBABILITIES, 3 * n);
    out.append(">THREE Homo sapiens frequency\n");
    random_bases(out, HOMO_SAPIENS, HOMO_SAPIENS_PROBABILITIES, 5 * n);
    write_stdout(out);
}
