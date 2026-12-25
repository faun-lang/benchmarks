// Parser: parse arithmetic and JSON with winnow.

mod calculator;
mod json;

use std::io::Read;

/// Each round adds its number to every line, so that no two are the same.
fn calculate(text: &str, rounds: usize) -> String {
    let (mut wrong, mut total) = (0, 0);
    for round in 0..rounds {
        for line in text.lines() {
            match calculator::evaluate(&format!("{line} + {round}")) {
                Ok(value) => total += value,
                Err(message) => wrong += message.len().min(1),
            }
        }
    }
    format!("{wrong} {total}")
}

fn parse(text: &str, rounds: usize) -> Result<String, String> {
    let mut totals = json::Totals::default();
    for round in 0..rounds {
        totals.add(&json::document(&format!("[{round},{text}]"))?);
    }
    let json::Totals { values, bytes, sum } = totals;
    Ok(format!("{values} {bytes} {}", sum.to_bits()))
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mut args = std::env::args().skip(1);
    let case = args.next().ok_or("no case")?;
    let rounds = args.next().ok_or("no rounds")?.parse()?;
    let mut text = String::new();
    std::io::stdin().read_to_string(&mut text)?;
    println!(
        "{}",
        match case.as_str() {
            "calculator" => calculate(&text, rounds),
            "json" => parse(&text, rounds)?,
            _ => return Err("unknown case".into()),
        }
    );
    Ok(())
}
