// Pidigits: the first N digits of pi by the unbounded spigot, ten to a line.
// Rust's standard library has no big integers, so a signed one is written
// here, in 32-bit limbs, as the C program's is.
use std::cmp::Ordering;

#[derive(Clone, Default)]
struct Big {
    limbs: Vec<u32>, // least significant first
    negative: bool,
}

impl Big {
    fn new(value: u32) -> Big {
        let mut big = Big {
            limbs: vec![value],
            negative: false,
        };
        big.trim();
        big
    }

    fn trim(&mut self) {
        while self.limbs.last() == Some(&0) {
            self.limbs.pop();
        }
        if self.limbs.is_empty() {
            self.negative = false;
        }
    }

    fn compare_magnitude(&self, other: &Big) -> Ordering {
        self.limbs
            .len()
            .cmp(&other.limbs.len())
            .then_with(|| self.limbs.iter().rev().cmp(other.limbs.iter().rev()))
    }

    fn compare(&self, other: &Big) -> Ordering {
        match (self.negative, other.negative) {
            (false, true) => Ordering::Greater,
            (true, false) => Ordering::Less,
            (false, false) => self.compare_magnitude(other),
            (true, true) => other.compare_magnitude(self),
        }
    }

    fn multiply(&mut self, m: u32) {
        let mut carry = 0u64;
        for limb in &mut self.limbs {
            let t = *limb as u64 * m as u64 + carry;
            *limb = t as u32;
            carry = t >> 32;
        }
        if carry != 0 {
            self.limbs.push(carry as u32);
        }
        self.trim();
    }

    /// Adds `other * m`, or takes it away where `subtract` is set. `other`
    /// is not negative.
    fn add_multiple(&mut self, other: &Big, m: u32, subtract: bool) {
        let mut product = Big {
            limbs: other.limbs.clone(),
            negative: subtract,
        };
        product.multiply(m);
        if self.negative == product.negative || self.limbs.is_empty() {
            let negative = if self.limbs.is_empty() {
                product.negative
            } else {
                self.negative
            };
            let len = self.limbs.len().max(product.limbs.len());
            self.limbs.resize(len, 0);
            let mut carry = 0u64;
            for (i, limb) in self.limbs.iter_mut().enumerate() {
                let t = *limb as u64 + *product.limbs.get(i).unwrap_or(&0) as u64 + carry;
                *limb = t as u32;
                carry = t >> 32;
            }
            if carry != 0 {
                self.limbs.push(carry as u32);
            }
            self.negative = negative;
            self.trim();
            return;
        }
        // Opposite signs: the smaller magnitude comes off the larger.
        let (big, small) = if self.compare_magnitude(&product) == Ordering::Less {
            (product, std::mem::take(self))
        } else {
            (std::mem::take(self), product)
        };
        let mut borrow = 0i64;
        let limbs = big
            .limbs
            .iter()
            .enumerate()
            .map(|(i, &limb)| {
                let mut t = limb as i64 - borrow - *small.limbs.get(i).unwrap_or(&0) as i64;
                borrow = (t < 0) as i64;
                t += borrow << 32;
                t as u32
            })
            .collect();
        *self = Big {
            limbs,
            negative: big.negative,
        };
        self.trim();
    }
}

struct Spigot {
    num: Big,
    acc: Big,
    den: Big,
}

impl Spigot {
    fn next_term(&mut self, k: u32) {
        let k2 = k * 2 + 1;
        self.acc.add_multiple(&self.num, 2, false);
        self.acc.multiply(k2);
        self.den.multiply(k2);
        self.num.multiply(k);
    }

    /// The digit the fraction holds, where `nth` is 3 and 4 alike: never
    /// above 9, so found by taking the denominator off until less is left.
    fn extract_digit(&self, nth: u32) -> u32 {
        let mut left = self.acc.clone();
        left.add_multiple(&self.num, nth, false);
        let mut digit = 0;
        while left.compare(&self.den) != Ordering::Less {
            left.add_multiple(&self.den, 1, true);
            digit += 1;
        }
        digit
    }

    fn eliminate_digit(&mut self, d: u32) {
        self.acc.add_multiple(&self.den, d, true);
        self.acc.multiply(10);
        self.num.multiply(10);
    }
}

fn main() {
    let Some(n) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<usize>().ok())
    else {
        eprintln!("usage: pidigits N");
        std::process::exit(2);
    };
    let mut spigot = Spigot {
        num: Big::new(1),
        acc: Big::new(0),
        den: Big::new(1),
    };
    let mut line = String::new();
    let mut i = 0;
    let mut k = 0;
    while i < n {
        k += 1;
        spigot.next_term(k);
        if spigot.num.compare(&spigot.acc) == Ordering::Greater {
            continue;
        }
        let d = spigot.extract_digit(3);
        if d != spigot.extract_digit(4) {
            continue;
        }
        line.push(char::from_digit(d, 10).unwrap());
        i += 1;
        if i % 10 == 0 {
            println!("{line}\t:{i}");
            line.clear();
        }
        spigot.eliminate_digit(d);
    }
    if !line.is_empty() {
        println!("{line:<10}\t:{i}");
    }
}
