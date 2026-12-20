// Suffix array: sort the suffixes of a generated text by prefix doubling, then find their common prefixes by Kasai's algorithm.
import std;
import os;

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Now and then a letter, and otherwise a copy of a stretch of the text so far.
fn generate(text: u8[>..]&, length: i64) {
    var state: u64 = 0;
    while text.len < length {
        let r = next_random(state);
        if text.len < 64 || r % 4 == 0 {
            text.push('a' + (r / 4 % 4) as u8);
        } else {
            let count = (8 + r / 16 % 56) as i64;
            let from = ((r >> 32) % text.len as u64) as i64;
            for i in from..from + count { text.push(text[i]); }
        }
    }
    text.resize(length, 0);
}

// Sorts `order` stably by rank into `sa`; ranks are below `count.len`.
fn sort_by_rank(order: u32[:], rank: u32[:], count: u32[:], sa: u32[:]) {
    fill(count, 0);
    for r in rank { count[r]++; }
    for c in 1..count.len { count[c] += count[c - 1]; }
    var j = order.len;
    while j > 0 {
        j--;
        let i = order[j];
        count[rank[i]]--;
        sa[count[rank[i]]] = i;
    }
}

// Ranks count from 1, and a position past the end ranks 0.
fn suffix_array(text: u8[:], sa: u32[>..]&) {
    let n = text.len;
    sa.push_n(0, n);
    var order: u32[>..] = [];
    var rank: u32[>..] = [];
    for i in n {
        order.push(i as u32);
        rank.push(text[i]);
    }
    var next: u32[>..] = [];
    next.push_n(0, n);
    var count: u32[>..] = [];
    count.push_n(0, max(n, 255) + 1);
    sort_by_rank(order, rank, count[..256], sa);
    var k = 1;
    while true {
        // By the rank k further on: those past the end first, then in the order of sa.
        order.clear();
        for i in max(n - k, 0)..n { order.push(i as u32); }
        for i in sa {
            if i as i64 >= k { order.push(i - k as u32); }
        }
        sort_by_rank(order, rank, count[..rank[sa[n - 1]] as i64 + 1], sa);
        next[sa[0]] = 1;
        for j in 1..n {
            let a = sa[j - 1] as i64;
            let b = sa[j] as i64;
            let a_after = if a + k < n { rank[a + k] } else { 0 };
            let b_after = if b + k < n { rank[b + k] } else { 0 };
            next[b] = next[a];
            if rank[a] != rank[b] || a_after != b_after { next[b]++; }
        }
        rank.copy_from(next);
        if rank[sa[n - 1]] as i64 == n { return; }
        k *= 2;
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: suffix-array N"); }
    var text: u8[>..] = [];
    generate(text, n);
    var sa: u32[>..] = [];
    suffix_array(text, sa);

    var rank: i64[>..] = [];
    rank.push_n(0, n);
    for r in n { rank[sa[r]] = r; }
    var sum: u64 = 0;
    var largest = 0;
    var h = 0;
    for i in n {
        if rank[i] == 0 {
            h = 0;
            continue;
        }
        let j = sa[rank[i] - 1] as i64;
        while i + h < n && j + h < n && text[i + h] == text[j + h] { h++; }
        sum += h as u64;
        largest = max(largest, h);
        if h > 0 { h--; }
    }

    var checksum: u64 = 0xcbf29ce484222325;
    for i in sa { checksum = (checksum ^ i as u64) * 0x100000001b3; }
    print(sum, " ", largest);
    print(checksum);
}
