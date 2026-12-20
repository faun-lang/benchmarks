// Hashmap: put, delete and look up keys in a hash table of its own, open addressing with linear probing.
import std;
import os;

enum Slot { Empty, Full { key: u64, value: u64 }, Deleted }

// `used` counts the slots that are not empty, deleted ones included.
struct Table { used: i64, slots: Slot[>..] }

// SplitMix64's finalizer.
fn mix(key: u64) -> u64 {
    var z = key;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// The slot that holds `key`, or else the empty slot where it would go.
fn probe(t: Table&, key: u64) -> i64 {
    let mask = t.slots.len - 1;
    var i = (mix(key) & mask as u64) as i64;
    loop {
        match t.slots[i] {
            Empty => { return i; },
            Full full => { if full.key == key { return i; } },
            _ => {},
        }
        i = (i + 1) & mask;
    }
}

fn grow(t: Table&) {
    var bigger = Table { used: 0, slots: [] };
    bigger.slots.resize(2 * t.slots.len, Slot.Empty);
    for slot in t.slots {
        match slot {
            Full full => {
                bigger.slots[probe(bigger, full.key)] = slot;
                bigger.used++;
            },
            _ => {},
        }
    }
    t = copy(bigger);
}

fn put(t: Table&, key: u64, value: u64) {
    if t.used * 10 >= t.slots.len * 7 { grow(t); }
    let i = probe(t, key);
    match t.slots[i] {
        Empty => { t.used++; },
        _ => {},
    }
    t.slots[i] = Slot.Full { key: key, value: value };
}

fn delete(t: Table&, key: u64) {
    let i = probe(t, key);
    match t.slots[i] {
        Full full => { t.slots[i] = Slot.Deleted; },
        _ => {},
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: hashmap N"); }
    var t = Table { used: 0, slots: [] };
    t.slots.resize(16, Slot.Empty);
    for key in n { put(t, key as u64, 2 * key as u64); }
    for key in n / 2 { delete(t, 2 * key as u64); }
    for key in n..n + n / 2 { put(t, key as u64, 2 * key as u64); }

    var found = 0;
    var sum: u64 = 0;
    for key in n + n / 2 {
        match t.slots[probe(t, key as u64)] {
            Full full => {
                found++;
                sum += full.value;
            },
            _ => {},
        }
    }
    print(found, " ", sum);
}
