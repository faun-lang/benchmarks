// Edit distance: how many letters to change to turn one word into another.

use std::io::{self, BufWriter, Write};

fn distance(from: &[u8], to: &[u8]) -> usize {
    // How far the letters of `from` so far are from each beginning of `to`.
    let mut row: Vec<usize> = (0..=to.len()).collect();
    for letter in from {
        let mut corner = row[0];
        row[0] += 1;
        for (i, other) in to.iter().enumerate() {
            let change = corner + usize::from(letter != other);
            corner = row[i + 1];
            row[i + 1] = change.min(row[i] + 1).min(corner + 1);
        }
    }
    row[to.len()]
}

fn main() -> io::Result<()> {
    let mut output = BufWriter::new(io::stdout().lock());
    for line in io::stdin().lines() {
        match line?.split_once(' ') {
            Some((from, to)) => {
                let distance = distance(from.as_bytes(), to.as_bytes());
                writeln!(output, "{from} {to} {distance}")?;
            }
            None => writeln!(output, "not two words")?,
        }
    }
    output.flush()
}
