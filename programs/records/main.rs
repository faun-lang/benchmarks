// Records: log events of four kinds, and add the log up ten times.

enum Event {
    Tick,
    Move { id: i32, dx: i16, dy: i16 },
    Say { id: i32, word: String },
    Quit { id: i32, code: u8 },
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

    fn event(&mut self) -> Event {
        match self.below(8) {
            0..4 => Event::Move {
                id: self.below(100000) as i32,
                dx: self.below(201) as i16 - 100,
                dy: self.below(201) as i16 - 100,
            },
            4..6 => {
                let id = self.below(100000) as i32;
                let length = 4 + self.below(12);
                let word = (0..length)
                    .map(|_| (b'a' + self.below(26) as u8) as char)
                    .collect();
                Event::Say { id, word }
            }
            6 => Event::Quit {
                id: self.below(100000) as i32,
                code: self.below(256) as u8,
            },
            _ => Event::Tick,
        }
    }
}

impl Event {
    fn weight(&self, pass: i64) -> i64 {
        match self {
            Event::Tick => 1,
            Event::Move { id, dx, dy } => *id as i64 + pass * *dx as i64 + *dy as i64,
            Event::Say { id, word } => {
                *id as i64 + pass * word.len() as i64 + word.as_bytes()[0] as i64
            }
            Event::Quit { id, code } => *id as i64 + pass * *code as i64,
        }
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = Random(0);
    let log: Vec<Event> = (0..n).map(|_| random.event()).collect();
    let total: i64 = (0..10)
        .map(|pass| log.iter().map(|event| event.weight(pass)).sum::<i64>())
        .sum();
    println!("{total}");
}
