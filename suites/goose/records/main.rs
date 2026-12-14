// Records: build a log of events of four kinds, and add it up four times.
// Goose's bench/rust/records.rs (Apache-2.0): see the suite's README for what differs.
// Variant records: see bench/goose/records_var.goose. A Rust `enum` is the
// single obvious way to write this, and it is a good one -- the discriminant is
// a byte and the compiler finds a niche for it inside the `String` payload -- but
// it is still a fixed enum: every element of the `Vec` is as large as the
// largest variant, and the `Say` text is a separate heap allocation on top.

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Reduction into [0, k), as C's uint64_t modulo; the result fits an i64.
fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

// Matches goose's print(i64) and bench.h's emit(): decimal, one per line.
fn emit(v: i64) {
    println!("{}", v);
}

const PASSES: i64 = 4;

enum Event {
    Tick,
    Move { id: i32, dx: i16, dy: i16 },
    Say { id: i32, text: String },
    Quit { id: i32, code: u8 },
}

// A word of 4..15 letters from its own chain, so the caller's stream advances
// once per event whatever the variant is.
fn word(seed: u64) -> String {
    let mut w = String::new();
    let mut r = xs_next(seed);
    let n = 4 + xs_mod(r, 12);
    for _ in 0..n {
        r = xs_next(r);
        w.push((b'a' + xs_mod(r, 26) as u8) as char);
    }
    w
}

fn main() {
    let Some(n) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: records SIZE");
        std::process::exit(2);
    };
    let mut log: Vec<Event> = Vec::new();
    let mut r: u64 = 12345;
    for _ in 0..n {
        r = xs_next(r);
        let k = xs_mod(r, 8);
        let id = xs_mod(r >> 3, 100000) as i32;
        if k < 4 {
            log.push(Event::Move {
                id,
                dx: (xs_mod(r >> 20, 201) - 100) as i16,
                dy: (xs_mod(r >> 40, 201) - 100) as i16,
            });
        } else if k < 6 {
            log.push(Event::Say { id, text: word(r) });
        } else if k < 7 {
            log.push(Event::Quit {
                id,
                code: xs_mod(r >> 20, 256) as u8,
            });
        } else {
            log.push(Event::Tick);
        }
    }
    let mut total: i64 = 0;
    for _ in 0..PASSES {
        for e in &log {
            total += match e {
                Event::Tick => 1,
                Event::Move { id, dx, dy } => *id as i64 + *dx as i64 + *dy as i64,
                Event::Say { id, text } => {
                    *id as i64 + text.len() as i64 + text.as_bytes()[0] as i64
                }
                Event::Quit { id, code } => *id as i64 + *code as i64,
            };
        }
    }
    emit(log.len() as i64);
    emit(total);
}
