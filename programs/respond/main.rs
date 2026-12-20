// Respond: build a response to each request, write it out as JSON, and drop both.
use std::fmt::Write;

const NAME_CHARS: &[u8] = b"abcdefghijklmnopqrstuvwxyz\"\\";
const SKU_CHARS: &[u8] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

struct Item {
    sku: String,
    quantity: u64,
    price: u64,
}

struct Response {
    id: u64,
    user: String,
    items: Vec<Item>,
}

// SplitMix64.
struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }

    fn below(&mut self, n: u64) -> u64 {
        self.next() % n
    }

    fn text(&mut self, chars: &[u8], length: u64) -> String {
        (0..length)
            .map(|_| chars[self.below(chars.len() as u64) as usize] as char)
            .collect()
    }

    fn request(&mut self) -> Response {
        let id = self.below(1000000);
        let length = 3 + self.below(8);
        let user = self.text(NAME_CHARS, length);
        let count = 1 + self.below(8);
        let items = (0..count)
            .map(|_| {
                let length = 4 + self.below(5);
                Item {
                    sku: self.text(SKU_CHARS, length),
                    quantity: 1 + self.below(5),
                    price: 100 + self.below(99900),
                }
            })
            .collect();
        Response { id, user, items }
    }
}

fn push_quoted(out: &mut String, text: &str) {
    out.push('"');
    for c in text.chars() {
        if c == '"' || c == '\\' {
            out.push('\\');
        }
        out.push(c);
    }
    out.push('"');
}

impl Response {
    fn to_json(&self) -> String {
        let mut out = String::new();
        write!(out, "{{\"id\":{},\"user\":", self.id).unwrap();
        push_quoted(&mut out, &self.user);
        out.push_str(",\"items\":[");
        for (i, item) in self.items.iter().enumerate() {
            if i > 0 {
                out.push(',');
            }
            out.push_str("{\"sku\":");
            push_quoted(&mut out, &item.sku);
            write!(out, ",\"qty\":{},\"price\":{}}}", item.quantity, item.price).unwrap();
        }
        let total: u64 = self
            .items
            .iter()
            .map(|item| item.quantity * item.price)
            .sum();
        write!(out, "],\"total\":{total}}}").unwrap();
        out
    }
}

fn main() {
    let requests: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = Random(0);
    let mut bytes = 0;
    let mut hash: u64 = 0xcbf29ce484222325;
    for _ in 0..requests {
        let json = random.request().to_json();
        bytes += json.len();
        // FNV-1a.
        for byte in json.bytes() {
            hash = (hash ^ byte as u64).wrapping_mul(0x100000001b3);
        }
    }
    println!("{bytes}\n{hash}");
}
