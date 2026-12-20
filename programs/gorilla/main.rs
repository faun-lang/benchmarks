// Gorilla: compress generated time series by delta-of-delta and XOR into bits, decompress it, and check the round trip.

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// Bits written into 64-bit words, most significant first.
#[derive(Default)]
struct Bits {
    words: Vec<u64>,
    length: usize,
}

impl Bits {
    fn put(&mut self, value: u64, width: usize) {
        let free = 64 - self.length % 64;
        if free == 64 {
            self.words.push(0);
        }
        let last = self.words.last_mut().unwrap();
        if width <= free {
            *last |= value << (free - width);
        } else {
            *last |= value >> (width - free);
            self.words.push(value << (64 - (width - free)));
        }
        self.length += width;
    }

    /// A delta of delta between -63 and 64 takes 7 bits, up to 256 9 bits, up to 2048 12 bits, and any other 32.
    fn put_delta(&mut self, d: i64) {
        match d {
            0 => self.put(0, 1),
            -63..=64 => {
                self.put(2, 2);
                self.put(d as u64 & 0x7f, 7);
            }
            -255..=256 => {
                self.put(6, 3);
                self.put(d as u64 & 0x1ff, 9);
            }
            -2047..=2048 => {
                self.put(14, 4);
                self.put(d as u64 & 0xfff, 12);
            }
            _ => {
                self.put(15, 4);
                self.put(d as u64 & 0xffffffff, 32);
            }
        }
    }

    fn put_xor(&mut self, x: u64, window: &mut Window) {
        if x == 0 {
            self.put(0, 1);
            return;
        }
        let leading = (x.leading_zeros() as usize).min(31);
        let trailing = x.trailing_zeros() as usize;
        if leading >= window.leading && trailing >= window.trailing {
            self.put(2, 2);
        } else {
            self.put(3, 2);
            self.put(leading as u64, 5);
            self.put((64 - leading - trailing) as u64 % 64, 6);
            *window = Window { leading, trailing };
        }
        self.put(x >> window.trailing, 64 - window.leading - window.trailing);
    }
}

/// The window of meaningful bits the last value wrote, as its leading and trailing zeros.
struct Window {
    leading: usize,
    trailing: usize,
}

struct Reader<'a> {
    words: &'a [u64],
    position: usize,
}

impl Reader<'_> {
    fn get(&mut self, width: usize) -> u64 {
        let offset = self.position % 64;
        let free = 64 - offset;
        let index = self.position / 64;
        self.position += width;
        let word = self.words[index] << offset;
        if width <= free {
            return word >> (64 - width);
        }
        let rest = width - free;
        word >> offset << rest | self.words[index + 1] >> (64 - rest)
    }

    fn get_signed(&mut self, width: usize) -> i64 {
        let field = self.get(width) as i64;
        if field > 1 << (width - 1) {
            field - (1 << width)
        } else {
            field
        }
    }

    fn get_delta(&mut self) -> i64 {
        if self.get(1) == 0 {
            0
        } else if self.get(1) == 0 {
            self.get_signed(7)
        } else if self.get(1) == 0 {
            self.get_signed(9)
        } else if self.get(1) == 0 {
            self.get_signed(12)
        } else {
            self.get_signed(32)
        }
    }

    fn get_xor(&mut self, window: &mut Window) -> u64 {
        if self.get(1) == 0 {
            return 0;
        }
        if self.get(1) == 1 {
            let leading = self.get(5) as usize;
            let length = match self.get(6) as usize {
                0 => 64,
                length => length,
            };
            *window = Window {
                leading,
                trailing: 64 - leading - length,
            };
        }
        self.get(64 - window.leading - window.trailing) << window.trailing
    }
}

fn compress(times: &[i64], values: &[f64]) -> Bits {
    let mut bits = Bits::default();
    bits.put(times[0] as u64, 64);
    bits.put(values[0].to_bits(), 64);
    let mut delta = 0;
    let mut window = Window {
        leading: 64,
        trailing: 64,
    };
    for i in 1..times.len() {
        let next = times[i] - times[i - 1];
        bits.put_delta(next - delta);
        delta = next;
        bits.put_xor(values[i].to_bits() ^ values[i - 1].to_bits(), &mut window);
    }
    bits
}

fn decompress(words: &[u64], n: usize) -> (Vec<i64>, Vec<f64>) {
    let mut reader = Reader { words, position: 0 };
    let mut times = Vec::with_capacity(n);
    let mut values = Vec::with_capacity(n);
    times.push(reader.get(64) as i64);
    let mut value = reader.get(64);
    values.push(f64::from_bits(value));
    let mut delta = 0;
    let mut window = Window {
        leading: 0,
        trailing: 0,
    };
    for _ in 1..n {
        delta += reader.get_delta();
        times.push(times.last().unwrap() + delta);
        value ^= reader.get_xor(&mut window);
        values.push(f64::from_bits(value));
    }
    (times, values)
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let mut state = 0;
    let (mut time, mut eighths) = (1_700_000_000i64, 80_000i64);
    let mut times = Vec::with_capacity(n);
    let mut values = Vec::with_capacity(n);
    for _ in 0..n {
        let r = next_random(&mut state);
        time += match r % 16 {
            0..12 => 60,
            12..15 => 40 + (r / 16 % 41) as i64,
            _ => 60 + (r / 16 % 4000) as i64,
        };
        let s = next_random(&mut state);
        if s % 4 != 0 {
            eighths += (s / 4 % 33) as i64 - 16;
        }
        times.push(time);
        values.push(eighths as f64 / 8.0);
    }

    let bits = compress(&times, &values);
    let (restored_times, restored_values) = decompress(&bits.words, n);
    assert!(
        restored_times == times && restored_values == values,
        "the round trip changed the samples"
    );
    let checksum = restored_times
        .iter()
        .zip(&restored_values)
        .fold(0u64, |sum, (&time, value)| {
            sum.wrapping_add(time as u64 ^ value.to_bits())
        });
    println!("{}\n{checksum}", bits.length);
}
