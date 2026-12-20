// Aho-Corasick: find every occurrence of many generated patterns in a generated text with one automaton.

const LETTERS: usize = 8;
const PATTERNS: usize = 2000;

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut state = 0;

    // The trie: node 0 is the root, and a child of 0 means none, since the root is no one's child.
    let mut next = vec![0u32; LETTERS];
    let mut outputs = vec![0u64];
    let mut ending = Vec::with_capacity(PATTERNS);
    for _ in 0..PATTERNS {
        let length = 4 + next_random(&mut state) % 8;
        let mut node = 0;
        for _ in 0..length {
            let c = (next_random(&mut state) % LETTERS as u64) as usize;
            if next[node * LETTERS + c] == 0 {
                next[node * LETTERS + c] = outputs.len() as u32;
                next.extend([0; LETTERS]);
                outputs.push(0);
            }
            node = next[node * LETTERS + c] as usize;
        }
        ending.push(node);
        outputs[node] += 1;
    }

    // Breadth first, so a node's failure is settled before its children's;
    // a missing child becomes the failure's child, which makes `next` a complete automaton.
    let mut fail = vec![0; outputs.len()];
    let mut queue: Vec<usize> = (0..LETTERS)
        .map(|c| next[c] as usize)
        .filter(|&child| child != 0)
        .collect();
    let mut head = 0;
    while head < queue.len() {
        let node = queue[head];
        head += 1;
        outputs[node] += outputs[fail[node]];
        for c in 0..LETTERS {
            let by_fail = next[fail[node] * LETTERS + c];
            let child = next[node * LETTERS + c] as usize;
            if child == 0 {
                next[node * LETTERS + c] = by_fail;
            } else {
                fail[child] = by_fail as usize;
                queue.push(child);
            }
        }
    }

    let mut text = Vec::with_capacity(n + 8);
    while text.len() < n {
        let r = next_random(&mut state);
        text.extend(r.to_le_bytes().map(|byte| byte & 7));
    }
    text.truncate(n);

    let mut matches = 0;
    let mut visits = vec![0u64; outputs.len()];
    let mut node = 0;
    for &letter in &text {
        node = next[node * LETTERS + letter as usize] as usize;
        matches += outputs[node];
        visits[node] += 1;
    }

    // Each visit to a node is a visit to every node on its failure chain; deepest first.
    for &node in queue.iter().rev() {
        visits[fail[node]] += visits[node];
    }
    let checksum = ending.iter().fold(0u64, |checksum, &node| {
        checksum.wrapping_mul(31).wrapping_add(visits[node])
    });
    println!("{matches}\n{checksum}");
}
