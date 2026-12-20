// Iterators: filter and map a long sequence of numbers, and sum what is left.
import std;
import os;

struct Numbered { k: u64, b: u64 }

fn mix(i: u64) -> u64 {
    var z = i + 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: iterators N"); }
    var count: u64 = 0;
    var sum: u64 = 0;
    var largest: u64 = 0;
    for round in 10 {
        var indices: u64[>..] = [];
        for i in round * n..round * n + n { indices.push(i as u64); }
        var kept: u64 = 0;
        let numbered = indices
            .map() { mix(it) % 1000 }
            .filter() { it % 3 != 0 }
            .map() { it * it }
            .map() { kept++; Numbered { k: kept - 1, b: it } }
            .filter() { it.k % 2 == 0 }
            .map() { it.b + it.k };
        for c in numbered {
            count++;
            sum += c;
            largest = max(largest, c);
        }
    }
    print("count ", count, "\nsum ", sum, "\nlargest ", largest);
}
