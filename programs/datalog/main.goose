// Datalog: compute the transitive closure of a random graph by semi-naive evaluation.
import std;
import os;
import dictionary;

let block_size = 64;

// Where a node's successors lie in the array of them all.
struct Span { start: i64, count: i64 }

fn next(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: datalog N"); }
    var state: u64 = 0;
    var successors: u64[>..] = [];
    var edge = dictionary<u64, Span> {};
    // A pair (x, y) is kept as the number x * 2^32 + y.
    var path = dictionary<u64, bool> {};
    var delta: u64[>..] = [];
    var checksum: u64 = 0;
    for x in n {
        let start = x / block_size * block_size;
        let size = min(n - start, block_size);
        let count = (next(state) % 3 + 1) as i64;
        edge.insert(x as u64, Span { start: successors.len, count: count });
        for k in count {
            let y = start as u64 + next(state) % size as u64;
            successors.push(y);
            if path.insert(x as u64 << 32 | y, true) {
                delta.push(x as u64 << 32 | y);
                checksum += x as u64 * y;
            }
        }
    }

    var rounds = 0;
    while delta.len > 0 {
        rounds++;
        var fresh: u64[>..] = [];
        for pair in delta {
            let x = pair >> 32;
            let span = edge.get(pair & 0xffffffff);
            guard span else { abort("a node with no edges"); }
            for z in successors[span.start..span.start + span.count] {
                if path.insert(x << 32 | z, true) {
                    fresh.push(x << 32 | z);
                    checksum += x * z;
                }
            }
        }
        delta = copy(fresh);
    }
    print(path.count, " ", rounds, " ", checksum);
}
