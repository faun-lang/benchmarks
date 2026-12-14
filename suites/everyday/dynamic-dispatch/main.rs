// Dynamic dispatch: send numbers through stages known only at run time.

use std::error::Error;
use std::io;

trait Stage {
    fn apply(&self, value: u64) -> u64;
}

struct Add(u64);
struct Multiply(u64);
struct Xor(u64);
struct Remainder(u64);

impl Stage for Add {
    fn apply(&self, value: u64) -> u64 {
        value.wrapping_add(self.0)
    }
}

impl Stage for Multiply {
    fn apply(&self, value: u64) -> u64 {
        value.wrapping_mul(self.0)
    }
}

impl Stage for Xor {
    fn apply(&self, value: u64) -> u64 {
        value ^ self.0
    }
}

impl Stage for Remainder {
    fn apply(&self, value: u64) -> u64 {
        value % self.0
    }
}

fn parse(line: &str) -> Result<Box<dyn Stage>, Box<dyn Error>> {
    let (name, n) = line.split_once(' ').ok_or("malformed stage")?;
    let n = n.parse()?;
    match name {
        "add" => Ok(Box::new(Add(n))),
        "multiply" => Ok(Box::new(Multiply(n))),
        "xor" => Ok(Box::new(Xor(n))),
        "remainder" => Ok(Box::new(Remainder(n))),
        _ => Err("unknown stage".into()),
    }
}

fn main() -> Result<(), Box<dyn Error>> {
    let count: u64 = std::env::args()
        .nth(1)
        .ok_or("usage: dynamic-dispatch COUNT < STAGES")?
        .parse()?;
    let mut stages = Vec::new();
    for line in io::stdin().lines() {
        stages.push(parse(&line?)?);
    }
    let mut sum: u64 = 0;
    for number in 0..count {
        let value = stages
            .iter()
            .fold(number, |value, stage| stage.apply(value));
        sum = sum.wrapping_add(value);
    }
    println!("{sum}");
    Ok(())
}
