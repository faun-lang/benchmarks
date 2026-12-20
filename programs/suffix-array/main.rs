// Suffix array: sort the suffixes of a generated text by prefix doubling, then find their common prefixes by Kasai's algorithm.

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// Now and then a letter, and otherwise a copy of a stretch of the text so far.
fn generate(length: usize) -> Vec<u8> {
    let mut text = Vec::with_capacity(length + 64);
    let mut state = 0;
    while text.len() < length {
        let r = next_random(&mut state);
        if text.len() < 64 || r % 4 == 0 {
            text.push(b'a' + (r / 4 % 4) as u8);
        } else {
            let count = 8 + (r / 16 % 56) as usize;
            let from = ((r >> 32) % text.len() as u64) as usize;
            for i in from..from + count {
                text.push(text[i]);
            }
        }
    }
    text.truncate(length);
    text
}

/// Sorts `order` stably by rank into `sa`; ranks are below `classes`.
fn sort_by_rank(order: &[u32], rank: &[u32], classes: usize, count: &mut Vec<u32>, sa: &mut [u32]) {
    count.clear();
    count.resize(classes, 0);
    for &r in rank {
        count[r as usize] += 1;
    }
    for c in 1..classes {
        count[c] += count[c - 1];
    }
    for &i in order.iter().rev() {
        let c = &mut count[rank[i as usize] as usize];
        *c -= 1;
        sa[*c as usize] = i;
    }
}

/// Ranks count from 1, and a position past the end ranks 0.
fn suffix_array(text: &[u8]) -> Vec<u32> {
    let n = text.len();
    let mut sa = vec![0; n];
    let mut order: Vec<u32> = (0..n as u32).collect();
    let mut rank: Vec<u32> = text.iter().map(|&b| b as u32).collect();
    let mut next = vec![0; n];
    let mut count = Vec::with_capacity(n.max(255) + 1);
    sort_by_rank(&order, &rank, 256, &mut count, &mut sa);
    let mut k = 1;
    loop {
        // By the rank k further on: those past the end first, then in the order of sa.
        order.clear();
        order.extend(n.saturating_sub(k) as u32..n as u32);
        order.extend(
            sa.iter()
                .filter(|&&i| i as usize >= k)
                .map(|&i| i - k as u32),
        );
        sort_by_rank(
            &order,
            &rank,
            rank[sa[n - 1] as usize] as usize + 1,
            &mut count,
            &mut sa,
        );
        let after = |i: usize| if i + k < n { rank[i + k] } else { 0 };
        next[sa[0] as usize] = 1;
        for j in 1..n {
            let (a, b) = (sa[j - 1] as usize, sa[j] as usize);
            next[b] = next[a] + (rank[a] != rank[b] || after(a) != after(b)) as u32;
        }
        std::mem::swap(&mut rank, &mut next);
        if rank[sa[n - 1] as usize] as usize == n {
            return sa;
        }
        k *= 2;
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let text = generate(n);
    let sa = suffix_array(&text);

    let mut rank = vec![0; n];
    for (r, &i) in sa.iter().enumerate() {
        rank[i as usize] = r;
    }
    let (mut sum, mut largest, mut h) = (0u64, 0, 0);
    for i in 0..n {
        if rank[i] == 0 {
            h = 0;
            continue;
        }
        let j = sa[rank[i] - 1] as usize;
        while i + h < n && j + h < n && text[i + h] == text[j + h] {
            h += 1;
        }
        sum += h as u64;
        largest = largest.max(h);
        h = h.saturating_sub(1);
    }

    let checksum = sa.iter().fold(0xcbf29ce484222325u64, |checksum, &i| {
        (checksum ^ i as u64).wrapping_mul(0x100000001b3)
    });
    println!("{sum} {largest}\n{checksum}");
}
