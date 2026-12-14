// Fasta: three DNA records, sixty bases to a line. The first repeats the ALU
// sequence; the other two draw bases at given frequencies from one linear
// congruential generator.
use std::io::{BufWriter, Write};

const ALU: &[u8] = b"GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG\
GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA\
CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT\
ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA\
GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG\
AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC\
AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

const IUB: &[(u8, f64)] = &[
    (b'a', 0.27),
    (b'c', 0.12),
    (b'g', 0.12),
    (b't', 0.27),
    (b'B', 0.02),
    (b'D', 0.02),
    (b'H', 0.02),
    (b'K', 0.02),
    (b'M', 0.02),
    (b'N', 0.02),
    (b'R', 0.02),
    (b'S', 0.02),
    (b'V', 0.02),
    (b'W', 0.02),
    (b'Y', 0.02),
];

const HOMO_SAPIENS: &[(u8, f64)] = &[
    (b'a', 0.3029549426680),
    (b'c', 0.1979883004921),
    (b'g', 0.1975473066391),
    (b't', 0.3015094502008),
];

const LINE: usize = 60;

/// The generator, drawing a number below one as the game's C does, in
/// single precision.
struct Random(u32);

impl Random {
    fn next(&mut self) -> f64 {
        self.0 = (self.0 * 3877 + 29573) % 139968;
        (self.0 as f32 / 139968.0) as f64
    }
}

/// `n` bases from `next`, sixty to a line.
fn write_bases(out: &mut impl Write, n: usize, mut next: impl FnMut() -> u8) {
    for i in 0..n {
        out.write_all(&[next()]).unwrap();
        if i % LINE == LINE - 1 {
            out.write_all(b"\n").unwrap();
        }
    }
    if n % LINE != 0 {
        out.write_all(b"\n").unwrap();
    }
}

/// The first base whose share of the cumulative frequencies holds `v`.
fn pick(table: &[(u8, f64)], mut v: f64) -> u8 {
    for &(base, p) in &table[..table.len() - 1] {
        v -= p;
        if v < 0.0 {
            return base;
        }
    }
    table[table.len() - 1].0
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: fasta N");
    let mut out = BufWriter::new(std::io::stdout().lock());
    let mut random = Random(42);
    out.write_all(b">ONE Homo sapiens alu\n").unwrap();
    let mut at = 0;
    write_bases(&mut out, 2 * n, || {
        at += 1;
        ALU[(at - 1) % ALU.len()]
    });
    out.write_all(b">TWO IUB ambiguity codes\n").unwrap();
    write_bases(&mut out, 3 * n, || pick(IUB, random.next()));
    out.write_all(b">THREE Homo sapiens frequency\n").unwrap();
    write_bases(&mut out, 5 * n, || pick(HOMO_SAPIENS, random.next()));
}
