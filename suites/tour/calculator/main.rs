// Calculator: work out lines such as `let x = 2; x * (3 + 4)`.

use std::collections::HashMap;
use std::io::{self, BufWriter, Write};

enum Problem {
    Malformed,
    UnknownName,
}

use Problem::{Malformed, UnknownName};

struct Parser<'a> {
    rest: &'a str,
    names: HashMap<&'a str, i64>,
}

impl<'a> Parser<'a> {
    fn accept(&mut self, text: &str) -> bool {
        self.rest = self.rest.trim_start_matches(' ');
        match self.rest.strip_prefix(text) {
            Some(rest) => {
                self.rest = rest;
                true
            }
            None => false,
        }
    }

    fn expect(&mut self, text: &str) -> Result<(), Problem> {
        if self.accept(text) {
            Ok(())
        } else {
            Err(Malformed)
        }
    }

    fn take_while(&mut self, matches: impl Fn(char) -> bool) -> &'a str {
        let end = self.rest.find(|c| !matches(c)).unwrap_or(self.rest.len());
        let (taken, rest) = self.rest.split_at(end);
        self.rest = rest;
        taken
    }

    fn line(&mut self) -> Result<i64, Problem> {
        while self.accept("let ") {
            let name = self.take_while(|c| c.is_ascii_alphabetic());
            self.expect("=")?;
            let value = self.sum()?;
            self.expect(";")?;
            self.names.insert(name, value);
        }
        let value = self.sum()?;
        if self.rest.is_empty() {
            Ok(value)
        } else {
            Err(Malformed)
        }
    }

    fn sum(&mut self) -> Result<i64, Problem> {
        let mut total = self.product()?;
        loop {
            if self.accept("+") {
                total += self.product()?;
            } else if self.accept("-") {
                total -= self.product()?;
            } else {
                return Ok(total);
            }
        }
    }

    fn product(&mut self) -> Result<i64, Problem> {
        let mut total = self.atom()?;
        while self.accept("*") {
            total *= self.atom()?;
        }
        Ok(total)
    }

    fn atom(&mut self) -> Result<i64, Problem> {
        if self.accept("(") {
            let value = self.sum()?;
            self.expect(")")?;
            return Ok(value);
        }
        let digits = self.take_while(|c| c.is_ascii_digit());
        if !digits.is_empty() {
            return digits.parse().map_err(|_| Malformed);
        }
        match self.take_while(|c| c.is_ascii_alphabetic()) {
            "" => Err(Malformed),
            name => self.names.get(name).copied().ok_or(UnknownName),
        }
    }
}

fn main() -> io::Result<()> {
    let mut output = BufWriter::new(io::stdout().lock());
    for line in io::stdin().lines() {
        let line = line?;
        let mut parser = Parser {
            rest: &line,
            names: HashMap::new(),
        };
        match parser.line() {
            Ok(value) => writeln!(output, "{value}")?,
            Err(Malformed | UnknownName) => writeln!(output, "error")?,
        }
    }
    output.flush()
}
