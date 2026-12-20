// Run-length encoding: write each run of a letter as the letter and a count.

use std::fmt::Write as _;
use std::io::{self, BufWriter, Write as _};

fn encode(line: &str) -> String {
    let mut encoded = String::new();
    for run in line.as_bytes().chunk_by(|a, b| a == b) {
        write!(encoded, "{}{}", run[0] as char, run.len()).unwrap();
    }
    encoded
}

fn main() -> io::Result<()> {
    let mut output = BufWriter::new(io::stdout().lock());
    for line in io::stdin().lines() {
        writeln!(output, "{}", encode(&line?))?;
    }
    output.flush()
}
