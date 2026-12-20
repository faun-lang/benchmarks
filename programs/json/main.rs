// Json: parse a JSON document again and again into a tree of values.

use std::io::{self, Read};

enum Value {
    Null,
    // The totals read no booleans, but the tree keeps them as the document has them.
    #[allow(dead_code)]
    Bool(bool),
    Number(i64),
    String(String),
    Array(Vec<Value>),
    Object(Vec<(String, Value)>),
}

struct Parser<'a> {
    text: &'a [u8],
    at: usize,
}

impl Parser<'_> {
    /// The next byte that is not a space, 0 at the end.
    fn peek(&mut self) -> u8 {
        while self
            .text
            .get(self.at)
            .is_some_and(|byte| matches!(byte, b' ' | b'\n' | b'\r' | b'\t'))
        {
            self.at += 1;
        }
        self.text.get(self.at).copied().unwrap_or(0)
    }

    fn accept(&mut self, byte: u8) -> bool {
        let found = self.peek() == byte;
        if found {
            self.at += 1;
        }
        found
    }

    fn expect(&mut self, byte: u8) -> Option<()> {
        self.accept(byte).then_some(())
    }

    fn literal(&mut self, word: &str, value: Value) -> Option<Value> {
        let found = self.text[self.at..].starts_with(word.as_bytes());
        self.at += word.len();
        found.then_some(value)
    }

    fn string(&mut self) -> Option<String> {
        self.expect(b'"')?;
        let length = self.text[self.at..].iter().position(|&byte| byte == b'"')?;
        let string = String::from_utf8(self.text[self.at..self.at + length].to_vec()).ok()?;
        self.at += length + 1;
        Some(string)
    }

    fn value(&mut self) -> Option<Value> {
        Some(match self.peek() {
            b'n' => self.literal("null", Value::Null)?,
            b't' => self.literal("true", Value::Bool(true))?,
            b'f' => self.literal("false", Value::Bool(false))?,
            b'"' => Value::String(self.string()?),
            b'[' => {
                self.at += 1;
                let mut items = Vec::new();
                if self.peek() != b']' {
                    loop {
                        items.push(self.value()?);
                        if !self.accept(b',') {
                            break;
                        }
                    }
                }
                self.expect(b']')?;
                Value::Array(items)
            }
            b'{' => {
                self.at += 1;
                let mut members = Vec::new();
                if self.peek() != b'}' {
                    loop {
                        let name = self.string()?;
                        self.expect(b':')?;
                        members.push((name, self.value()?));
                        if !self.accept(b',') {
                            break;
                        }
                    }
                }
                self.expect(b'}')?;
                Value::Object(members)
            }
            _ => {
                let rest = &self.text[self.at..];
                let length = rest
                    .iter()
                    .take_while(|&&byte| byte == b'-' || byte.is_ascii_digit())
                    .count();
                self.at += length;
                Value::Number(std::str::from_utf8(&rest[..length]).ok()?.parse().ok()?)
            }
        })
    }
}

fn parse(text: &[u8]) -> Option<Value> {
    let mut parser = Parser { text, at: 0 };
    let value = parser.value()?;
    (parser.peek() == 0).then_some(value)
}

#[derive(Default)]
struct Totals {
    values: usize,
    bytes: usize,
    sum: i64,
}

impl Totals {
    /// Count a value and everything in it: the bytes of each string and name, and each number.
    fn add(&mut self, value: &Value) {
        self.values += 1;
        match value {
            Value::Number(number) => self.sum += number,
            Value::String(string) => self.bytes += string.len(),
            Value::Array(items) => items.iter().for_each(|item| self.add(item)),
            Value::Object(members) => {
                for (name, item) in members {
                    self.bytes += name.len();
                    self.add(item);
                }
            }
            Value::Null | Value::Bool(_) => {}
        }
    }
}

fn main() -> io::Result<()> {
    let runs: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let mut document = String::new();
    io::stdin().read_to_string(&mut document)?;
    let mut totals = Totals::default();
    for run in 0..runs {
        let text = format!("[{run},{document}]");
        let value = parse(text.as_bytes()).expect("malformed JSON");
        totals.add(&value);
    }
    println!("{} {} {}", totals.values, totals.bytes, totals.sum);
    Ok(())
}
