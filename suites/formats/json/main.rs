// JSON: parse a document from standard input, and count what it holds.

use std::io::{self, Read};
use std::process::exit;

// The walk reads no booleans or floats, but the tree holds them as any
// parser's would.
#[allow(dead_code)]
enum Json {
    Null,
    Bool(bool),
    Int(i64),
    Float(f64),
    String(String),
    Array(Vec<Json>),
    Object(Vec<(String, Json)>),
}

struct Parser<'a> {
    text: &'a [u8],
    at: usize,
}

type Parsed<T> = Result<T, String>;

impl Parser<'_> {
    fn skip(&mut self) {
        while self.at < self.text.len() && b" \t\n\r".contains(&self.text[self.at]) {
            self.at += 1;
        }
    }

    fn peek(&self) -> Option<u8> {
        self.text.get(self.at).copied()
    }

    fn expect(&mut self, byte: u8) -> Parsed<()> {
        self.skip();
        if self.peek() != Some(byte) {
            return Err(format!("expected {} at {}", byte as char, self.at));
        }
        self.at += 1;
        Ok(())
    }

    fn literal(&mut self, word: &str, value: Json) -> Parsed<Json> {
        if !self.text[self.at..].starts_with(word.as_bytes()) {
            return Err(format!("unexpected token at {}", self.at));
        }
        self.at += word.len();
        Ok(value)
    }

    fn value(&mut self) -> Parsed<Json> {
        self.skip();
        match self.peek() {
            Some(b'{') => self.object(),
            Some(b'[') => self.array(),
            Some(b'"') => Ok(Json::String(self.string()?)),
            Some(b't') => self.literal("true", Json::Bool(true)),
            Some(b'f') => self.literal("false", Json::Bool(false)),
            Some(b'n') => self.literal("null", Json::Null),
            Some(b'-' | b'0'..=b'9') => self.number(),
            _ => Err(format!("unexpected token at {}", self.at)),
        }
    }

    fn array(&mut self) -> Parsed<Json> {
        self.at += 1;
        let mut elements = Vec::new();
        self.skip();
        if self.peek() == Some(b']') {
            self.at += 1;
            return Ok(Json::Array(elements));
        }
        loop {
            elements.push(self.value()?);
            self.skip();
            match self.peek() {
                Some(b',') => self.at += 1,
                Some(b']') => {
                    self.at += 1;
                    return Ok(Json::Array(elements));
                }
                _ => return Err(format!("expected , or ] at {}", self.at)),
            }
        }
    }

    fn object(&mut self) -> Parsed<Json> {
        self.at += 1;
        let mut members = Vec::new();
        self.skip();
        if self.peek() == Some(b'}') {
            self.at += 1;
            return Ok(Json::Object(members));
        }
        loop {
            self.skip();
            if self.peek() != Some(b'"') {
                return Err(format!("expected a name at {}", self.at));
            }
            let name = self.string()?;
            self.expect(b':')?;
            members.push((name, self.value()?));
            self.skip();
            match self.peek() {
                Some(b',') => self.at += 1,
                Some(b'}') => {
                    self.at += 1;
                    return Ok(Json::Object(members));
                }
                _ => return Err(format!("expected , or }} at {}", self.at)),
            }
        }
    }

    fn hex(&mut self) -> Parsed<u32> {
        let digits = self
            .text
            .get(self.at..self.at + 4)
            .ok_or("unexpected end")?;
        let digits = std::str::from_utf8(digits).map_err(|error| error.to_string())?;
        self.at += 4;
        u32::from_str_radix(digits, 16).map_err(|error| error.to_string())
    }

    fn string(&mut self) -> Parsed<String> {
        self.at += 1;
        let mut out = Vec::new();
        loop {
            let byte = self.peek().ok_or("unclosed string")?;
            self.at += 1;
            match byte {
                b'"' => return String::from_utf8(out).map_err(|error| error.to_string()),
                b'\\' => {
                    let escape = self.peek().ok_or("unclosed string")?;
                    self.at += 1;
                    let decoded = match escape {
                        b'"' => '"',
                        b'\\' => '\\',
                        b'/' => '/',
                        b'b' => '\u{8}',
                        b'f' => '\u{c}',
                        b'n' => '\n',
                        b'r' => '\r',
                        b't' => '\t',
                        b'u' => {
                            let mut code = self.hex()?;
                            // A surrogate pair is one character in two escapes.
                            if (0xd800..0xdc00).contains(&code) {
                                if !self.text[self.at..].starts_with(b"\\u") {
                                    return Err("lone surrogate".into());
                                }
                                self.at += 2;
                                let low = self.hex()?;
                                code = 0x10000 + ((code - 0xd800) << 10) + (low - 0xdc00);
                            }
                            char::from_u32(code).ok_or("bad escape")?
                        }
                        _ => return Err(format!("bad escape at {}", self.at)),
                    };
                    out.extend_from_slice(decoded.encode_utf8(&mut [0; 4]).as_bytes());
                }
                _ => out.push(byte),
            }
        }
    }

    fn number(&mut self) -> Parsed<Json> {
        let start = self.at;
        while self.at < self.text.len() && b"+-0123456789.eE".contains(&self.text[self.at]) {
            self.at += 1;
        }
        let written = std::str::from_utf8(&self.text[start..self.at]).unwrap();
        if written.contains(['.', 'e', 'E']) {
            written
                .parse()
                .map(Json::Float)
                .map_err(|error| error.to_string())
        } else {
            written
                .parse()
                .map(Json::Int)
                .map_err(|error| error.to_string())
        }
    }
}

// How many values, the sum of the integers, and the bytes of the strings,
// member names included.
#[derive(Default)]
struct Tally {
    values: u64,
    ints: i64,
    strings: u64,
}

impl Tally {
    fn add(&mut self, value: &Json) {
        self.values += 1;
        match value {
            Json::Int(n) => self.ints += n,
            Json::String(text) => self.strings += text.len() as u64,
            Json::Array(elements) => elements.iter().for_each(|element| self.add(element)),
            Json::Object(members) => {
                for (name, member) in members {
                    self.strings += name.len() as u64;
                    self.add(member);
                }
            }
            Json::Null | Json::Bool(_) | Json::Float(_) => {}
        }
    }
}

fn main() -> io::Result<()> {
    let mut text = Vec::new();
    io::stdin().read_to_end(&mut text)?;
    let mut parser = Parser { text: &text, at: 0 };
    let document = parser.value().and_then(|document| {
        parser.skip();
        if parser.at == text.len() {
            Ok(document)
        } else {
            Err("text after the document".into())
        }
    });
    let document = document.unwrap_or_else(|error| {
        eprintln!("{error}");
        exit(1)
    });
    let mut tally = Tally::default();
    tally.add(&document);
    println!(
        "values {} ints {} strings {}",
        tally.values, tally.ints, tally.strings
    );
    Ok(())
}
