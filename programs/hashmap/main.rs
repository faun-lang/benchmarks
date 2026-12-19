// Hashmap: put, delete and look up keys in a hash table of its own, open addressing with linear probing.

#[derive(Clone, Copy, PartialEq)]
enum Slot {
    Empty,
    Full { key: u64, value: u64 },
    Deleted,
}

struct Table {
    slots: Vec<Slot>,
    used: usize,
}

// SplitMix64's finalizer.
fn mix(mut key: u64) -> u64 {
    key = (key ^ (key >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    key = (key ^ (key >> 27)).wrapping_mul(0x94d049bb133111eb);
    key ^ (key >> 31)
}

impl Table {
    fn new(capacity: usize) -> Self {
        Table {
            slots: vec![Slot::Empty; capacity],
            used: 0,
        }
    }

    /// The slot that holds `key`, or else the empty slot where it would go.
    fn probe(&self, key: u64) -> usize {
        let mask = self.slots.len() - 1;
        let mut i = mix(key) as usize & mask;
        loop {
            match self.slots[i] {
                Slot::Empty => return i,
                Slot::Full { key: k, .. } if k == key => return i,
                _ => i = (i + 1) & mask,
            }
        }
    }

    fn put(&mut self, key: u64, value: u64) {
        if self.used * 10 >= self.slots.len() * 7 {
            self.grow();
        }
        let i = self.probe(key);
        if self.slots[i] == Slot::Empty {
            self.used += 1;
        }
        self.slots[i] = Slot::Full { key, value };
    }

    fn grow(&mut self) {
        let old = std::mem::replace(self, Table::new(self.slots.len() * 2));
        for slot in old.slots {
            if let Slot::Full { key, value } = slot {
                self.put(key, value);
            }
        }
    }

    fn delete(&mut self, key: u64) {
        let i = self.probe(key);
        if let Slot::Full { .. } = self.slots[i] {
            self.slots[i] = Slot::Deleted;
        }
    }

    fn get(&self, key: u64) -> Option<u64> {
        match self.slots[self.probe(key)] {
            Slot::Full { value, .. } => Some(value),
            _ => None,
        }
    }
}

fn main() {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut table = Table::new(16);
    for key in 0..n {
        table.put(key, 2 * key);
    }
    for key in (0..n).step_by(2) {
        table.delete(key);
    }
    for key in n..n + n / 2 {
        table.put(key, 2 * key);
    }

    let (mut found, mut sum) = (0, 0);
    for key in 0..n + n / 2 {
        if let Some(value) = table.get(key) {
            found += 1;
            sum += value;
        }
    }
    println!("{found} {sum}");
}
