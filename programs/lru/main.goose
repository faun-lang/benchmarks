// LRU: a cache of fixed capacity that evicts the least recently used entry.
import std;
import os;
import dictionary;

let CAPACITY = 32768;
let KEYS: u64 = 65536;

struct Entry { key: u32, value: u32, previous: i64, next: i64 }

// The entries are linked by their indices in a list from the most recently
// used to the least, around entry 0, which holds no key.
root struct Lru { entries: Entry[>..] = [], index: dictionary<u32, i64> = dictionary<u32, i64> {} }

fn unlink(c: Lru&, e: i64) {
    let previous = c.entries[e].previous;
    let next = c.entries[e].next;
    c.entries[previous].next = next;
    c.entries[next].previous = previous;
}

fn push_front(c: Lru&, e: i64) {
    let first = c.entries[0].next;
    c.entries[e].previous = 0;
    c.entries[e].next = first;
    c.entries[first].previous = e;
    c.entries[0].next = e;
}

fn get(c: Lru&, key: u32, value: u32&) -> bool {
    let found = c.index.get(key);
    guard found else { return false; }
    let e = found;
    unlink(c, e);
    push_front(c, e);
    value = c.entries[e].value;
    return true;
}

fn put(c: Lru&, key: u32, value: u32) {
    var e = 0;
    let found = c.index.get(key);
    if found {
        e = found;
        unlink(c, e);
    } else if c.entries.len <= CAPACITY {
        e = c.entries.len;
        c.entries.push(Entry { key: key, value: value, previous: 0, next: 0 });
        c.index.insert(key, e);
    } else {
        e = c.entries[0].previous;
        unlink(c, e);
        c.index.remove(c.entries[e].key);
        c.index.insert(key, e);
    }
    c.entries[e].key = key;
    c.entries[e].value = value;
    push_front(c, e);
}

// Knuth's MMIX generator.
fn random_key(seed: u64&) -> u32 {
    seed = seed * 6364136223846793005 + 1442695040888963407;
    return ((seed >> 32) % KEYS) as! u32;
}

fn main() {
    let steps, ok = parse_int(args()[1]);
    guard ok else { abort("usage: lru STEPS"); }
    var cache = Lru { .. };
    cache.entries.push(Entry { key: 0, value: 0, previous: 0, next: 0 });
    var seed: u64 = 0;
    var hits = 0;
    var misses = 0;
    var sum: u64 = 0;
    for step in steps {
        var value: u32 = 0;
        if get(cache, random_key(seed), value) {
            hits++;
            sum += value;
        } else {
            misses++;
        }
        put(cache, random_key(seed), step as! u32);
    }
    print(hits, " ", misses, " ", sum);
}
