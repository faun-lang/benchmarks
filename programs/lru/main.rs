// LRU: a cache of fixed capacity that evicts the least recently used entry.
use std::collections::HashMap;

const CAPACITY: usize = 32768;
const KEYS: u64 = 65536;

#[derive(Clone, Copy, Default)]
struct Entry {
    key: u32,
    value: u32,
    previous: usize,
    next: usize,
}

/// The entries are linked by their indices in a list from the most recently
/// used to the least, around entry 0, which holds no key.
struct Lru {
    entries: Vec<Entry>,
    index: HashMap<u32, usize>,
}

impl Lru {
    fn new() -> Self {
        let mut entries = Vec::with_capacity(CAPACITY + 1);
        entries.push(Entry::default());
        Lru {
            entries,
            index: HashMap::with_capacity(CAPACITY),
        }
    }

    fn unlink(&mut self, e: usize) {
        let Entry { previous, next, .. } = self.entries[e];
        self.entries[previous].next = next;
        self.entries[next].previous = previous;
    }

    fn push_front(&mut self, e: usize) {
        let first = self.entries[0].next;
        self.entries[e].previous = 0;
        self.entries[e].next = first;
        self.entries[first].previous = e;
        self.entries[0].next = e;
    }

    fn get(&mut self, key: u32) -> Option<u32> {
        let e = *self.index.get(&key)?;
        self.unlink(e);
        self.push_front(e);
        Some(self.entries[e].value)
    }

    fn put(&mut self, key: u32, value: u32) {
        let e = match self.index.get(&key) {
            Some(&e) => {
                self.unlink(e);
                e
            }
            None if self.entries.len() <= CAPACITY => {
                self.entries.push(Entry::default());
                self.index.insert(key, self.entries.len() - 1);
                self.entries.len() - 1
            }
            None => {
                let e = self.entries[0].previous;
                self.unlink(e);
                self.index.remove(&self.entries[e].key);
                self.index.insert(key, e);
                e
            }
        };
        self.entries[e].key = key;
        self.entries[e].value = value;
        self.push_front(e);
    }
}

fn main() {
    let steps: u32 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(100000);
    let mut seed = 0u64;
    let mut random_key = || {
        seed = seed
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        ((seed >> 32) % KEYS) as u32
    };
    let mut cache = Lru::new();
    let (mut hits, mut misses, mut sum) = (0u64, 0u64, 0u64);
    for step in 0..steps {
        match cache.get(random_key()) {
            Some(value) => {
                hits += 1;
                sum += value as u64;
            }
            None => misses += 1,
        }
        cache.put(random_key(), step);
    }
    println!("{hits} {misses} {sum}");
}
