// Concordance: list the words of a text in alphabetical order, each with the lines it is on.
use std::collections::BTreeMap;
use std::io::{self, BufWriter, Write};

fn main() -> io::Result<()> {
    let mut index: BTreeMap<String, Vec<usize>> = BTreeMap::new();
    for (number, text) in (1..).zip(io::stdin().lines()) {
        let mut text = text?;
        text.make_ascii_lowercase();
        // A word is a run of letters, and any character past ASCII is one.
        for word in text.split(|c: char| c.is_ascii() && !c.is_ascii_alphabetic()) {
            if word.is_empty() {
                continue;
            }
            if let Some(lines) = index.get_mut(word) {
                if lines.last() != Some(&number) {
                    lines.push(number);
                }
            } else {
                index.insert(word.to_string(), vec![number]);
            }
        }
    }

    let mut out = BufWriter::new(io::stdout().lock());
    for (word, lines) in &index {
        write!(out, "{word}")?;
        for line in lines {
            write!(out, " {line}")?;
        }
        writeln!(out)?;
    }

    let mut most = 0;
    let mut start = String::new();
    for a in 'a'..='z' {
        for b in 'a'..='z' {
            let low = format!("{a}{b}");
            let high = format!("{a}{}", (b as u8 + 1) as char);
            let count = index.range(low.clone()..high).count();
            if count > most {
                most = count;
                start = low;
            }
        }
    }
    writeln!(out, "most start with {start}: {most}")?;
    out.flush()
}
