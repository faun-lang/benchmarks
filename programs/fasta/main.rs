// Fasta: write a repeated DNA sequence and two random ones, sixty bases to a line.
use std::io::{self, BufWriter, Write};

const ALU: &[u8] = b"GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

const IUB: [(u8, f64); 15] = [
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

const HOMO_SAPIENS: [(u8, f64); 4] = [
    (b'a', 0.3029549426680),
    (b'c', 0.1979883004921),
    (b'g', 0.1975473066391),
    (b't', 0.3015094502008),
];

struct Random {
    seed: u32,
}

impl Random {
    fn fraction(&mut self) -> f64 {
        self.seed = (self.seed * 3877 + 29573) % 139968;
        self.seed as f64 / 139968.0
    }
}

fn pick(table: &[(u8, f64)], mut fraction: f64) -> u8 {
    for &(base, probability) in table {
        fraction -= probability;
        if fraction < 0.0 {
            return base;
        }
    }
    table[table.len() - 1].0
}

fn repeat(out: &mut impl Write, sequence: &[u8], n: usize) -> io::Result<()> {
    for i in 0..n {
        out.write_all(&[sequence[i % sequence.len()]])?;
        if i % 60 == 59 {
            out.write_all(b"\n")?;
        }
    }
    if n % 60 != 0 {
        out.write_all(b"\n")?;
    }
    Ok(())
}

fn random_bases(
    out: &mut impl Write,
    table: &[(u8, f64)],
    n: usize,
    random: &mut Random,
) -> io::Result<()> {
    for i in 0..n {
        out.write_all(&[pick(table, random.fraction())])?;
        if i % 60 == 59 {
            out.write_all(b"\n")?;
        }
    }
    if n % 60 != 0 {
        out.write_all(b"\n")?;
    }
    Ok(())
}

fn main() -> io::Result<()> {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut out = BufWriter::new(io::stdout().lock());
    let mut random = Random { seed: 42 };
    writeln!(out, ">ONE Homo sapiens alu")?;
    repeat(&mut out, ALU, 2 * n)?;
    writeln!(out, ">TWO IUB ambiguity codes")?;
    random_bases(&mut out, &IUB, 3 * n, &mut random)?;
    writeln!(out, ">THREE Homo sapiens frequency")?;
    random_bases(&mut out, &HOMO_SAPIENS, 5 * n, &mut random)?;
    out.flush()
}
