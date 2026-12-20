// Aho-Corasick: find every occurrence of many generated patterns in a generated text with one automaton.
import std;
import os;

let letters = 8;
let patterns = 2000;

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: aho-corasick N"); }
    var state: u64 = 0;

    // The trie: node 0 is the root, and a child of 0 means none, since the root is no one's child.
    var next: u32[>..] = [];
    next.push_n(0, letters);
    var outputs: u64[>..] = [0];
    var ending: i64[>..] = [];
    for p in patterns {
        let length = 4 + next_random(state) % 8;
        var node = 0;
        for i in length {
            let c = (next_random(state) % letters as u64) as i64;
            if next[node * letters + c] == 0 {
                next[node * letters + c] = outputs.len as u32;
                next.push_n(0, letters);
                outputs.push(0);
            }
            node = next[node * letters + c] as i64;
        }
        ending.push(node);
        outputs[node]++;
    }

    // Breadth first, so a node's failure is settled before its children's;
    // a missing child becomes the failure's child, which makes `next` a complete automaton.
    var fail: i64[>..] = [];
    fail.push_n(0, outputs.len);
    var queue: i64[>..] = [];
    for c in letters {
        if next[c] != 0 { queue.push(next[c] as i64); }
    }
    var head = 0;
    while head < queue.len {
        let node = queue[head];
        head++;
        outputs[node] += outputs[fail[node]];
        for c in letters {
            let by_fail = next[fail[node] * letters + c];
            let child = next[node * letters + c];
            if child == 0 {
                next[node * letters + c] = by_fail;
            } else {
                fail[child] = by_fail as i64;
                queue.push(child as i64);
            }
        }
    }

    var text: u8[>..] = [];
    while text.len < n {
        let r = next_random(state);
        for i in 8 { text.push((r >> (8 * i) & 7) as u8); }
    }
    text.resize(n, 0);

    var matches: u64 = 0;
    var visits: u64[>..] = [];
    visits.push_n(0, outputs.len);
    var node = 0;
    for letter in text {
        node = next[node * letters + letter] as i64;
        matches += outputs[node];
        visits[node]++;
    }

    // Each visit to a node is a visit to every node on its failure chain; deepest first.
    var i = queue.len;
    while i > 0 {
        i--;
        visits[fail[queue[i]]] += visits[queue[i]];
    }
    var checksum: u64 = 0;
    for end in ending { checksum = checksum * 31 + visits[end]; }
    print(matches);
    print(checksum);
}
