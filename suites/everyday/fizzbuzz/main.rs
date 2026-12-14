use std::io::{self, BufWriter, Write};

fn fizzbuzz(n: u32) -> String {
    match (n % 3, n % 5) {
        (0, 0) => "FizzBuzz".to_string(),
        (0, _) => "Fizz".to_string(),
        (_, 0) => "Buzz".to_string(),
        _ => n.to_string(),
    }
}

fn main() -> io::Result<()> {
    let last: u32 = std::env::args()
        .nth(1)
        .and_then(|last| last.parse().ok())
        .expect("usage: fizzbuzz LAST");
    let mut output = BufWriter::new(io::stdout().lock());
    for n in 1..=last {
        writeln!(output, "{}", fizzbuzz(n))?;
    }
    output.flush()
}
