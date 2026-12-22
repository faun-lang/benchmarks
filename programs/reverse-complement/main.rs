// Reverse-complement: write each DNA record as its strand's other half, back to front.
use std::io::{self, BufWriter, Write};

fn complements() -> [u8; 256] {
    let mut table = std::array::from_fn(|i| i as u8);
    for (code, other) in b"ACGTUMRWSYKVHDBN".iter().zip(b"TGCAAKYWSRMBDHVN") {
        table[*code as usize] = *other;
        table[code.to_ascii_lowercase() as usize] = *other;
    }
    table
}

fn write_reversed(output: &mut impl Write, bases: &[u8], table: &[u8; 256]) -> io::Result<()> {
    let reversed: Vec<u8> = bases
        .iter()
        .rev()
        .map(|&base| table[base as usize])
        .collect();
    for line in reversed.chunks(60) {
        output.write_all(line)?;
        output.write_all(b"\n")?;
    }
    Ok(())
}

fn main() -> io::Result<()> {
    let table = complements();
    let mut output = BufWriter::new(io::stdout().lock());
    let mut bases = Vec::new();
    for line in io::stdin().lines() {
        let line = line?;
        if line.starts_with('>') {
            write_reversed(&mut output, &bases, &table)?;
            bases.clear();
            writeln!(output, "{line}")?;
        } else {
            bases.extend_from_slice(line.as_bytes());
        }
    }
    write_reversed(&mut output, &bases, &table)?;
    output.flush()
}
