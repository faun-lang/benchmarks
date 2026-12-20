// Havlak: find the loops of random control-flow graphs by Havlak's algorithm.

const OUTER_LOOPS: usize = 50;

/// A loop of ten blocks, three loops deep, as links between offsets from its first.
const BASE_LOOP: [(usize, usize); 15] = [
    (0, 1),
    (1, 2),
    (1, 3),
    (2, 4),
    (3, 4),
    (4, 5),
    (5, 6),
    (5, 7),
    (6, 8),
    (7, 8),
    (8, 9),
    (8, 5),
    (4, 1),
    (9, 0),
    (9, 10),
];

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// A loop from block `at` holding base loops and loops like itself, nested at
/// most five deep; returns the block after it.
fn nest(links: &mut Vec<(usize, usize)>, state: &mut u64, mut at: usize, depth: u32) -> usize {
    let top = at;
    at += 1;
    links.push((top, at));
    for _ in 0..1 + next_random(state) % 6 {
        if next_random(state) % 4 == 0 && depth < 5 {
            at = nest(links, state, at, depth + 1);
        } else {
            links.extend(BASE_LOOP.iter().map(|&(from, to)| (at + from, at + to)));
            at += 10;
        }
    }
    links.push((at, at + 1));
    links.push((at, top));
    at + 1
}

/// Depth-first numbering: each block's number, the blocks in the order numbered,
/// and the last number beneath each.
struct Search {
    number: Vec<Option<usize>>,
    order: Vec<usize>,
    last: Vec<usize>,
}

fn search(successors: &[Vec<usize>], found: &mut Search, at: usize) {
    let here = found.order.len();
    found.number[at] = Some(here);
    found.order.push(at);
    for &next in &successors[at] {
        if found.number[next].is_none() {
            search(successors, found, next);
        }
    }
    found.last[here] = found.order.len() - 1;
}

fn find(parent: &mut [usize], x: usize) -> usize {
    if parent[x] != x {
        parent[x] = find(parent, parent[x]);
    }
    parent[x]
}

/// The number of loops in the graph and the sum of their depths.
fn find_loops(successors: &[Vec<usize>], predecessors: &[Vec<usize>]) -> (u64, u64) {
    let count = successors.len();
    let mut found = Search {
        number: vec![None; count],
        order: Vec::with_capacity(count),
        last: vec![0; count],
    };
    search(successors, &mut found, 0);
    let Search {
        number,
        order,
        last,
    } = found;

    // Each block's predecessors by number: back from beneath it, or other.
    let mut back = vec![Vec::new(); count];
    let mut other = vec![Vec::new(); count];
    for w in 0..count {
        for &predecessor in &predecessors[order[w]] {
            let v = number[predecessor].unwrap();
            if w <= v && v <= last[w] {
                back[w].push(v);
            } else {
                other[w].push(v);
            }
        }
    }

    let mut parent: Vec<usize> = (0..count).collect();
    let mut header = parent.clone();
    let mut pooled = vec![false; count];
    let mut is_header = vec![false; count];
    for w in (0..count).rev() {
        let mut pool = Vec::new();
        for &v in &back[w] {
            if v == w {
                is_header[w] = true;
                continue;
            }
            let x = find(&mut parent, v);
            if !pooled[x] {
                pooled[x] = true;
                pool.push(x);
            }
        }
        let mut i = 0;
        while i < pool.len() {
            for &y in &other[pool[i]] {
                let y = find(&mut parent, y);
                // A block outside the header's subtree would make the loop irreducible.
                if y != w && w <= y && y <= last[w] && !pooled[y] {
                    pooled[y] = true;
                    pool.push(y);
                }
            }
            i += 1;
        }
        if !pool.is_empty() {
            is_header[w] = true;
        }
        for &x in &pool {
            parent[x] = w;
            header[x] = w;
        }
    }

    // A header's own header was numbered before it, so its depth is known.
    let mut depth = vec![0; count];
    let (mut loops, mut depths) = (0, 0);
    for w in 0..count {
        depth[w] = if header[w] == w {
            1
        } else {
            depth[header[w]] + 1
        };
        if is_header[w] {
            loops += 1;
            depths += depth[w];
        }
    }
    (loops, depths)
}

fn main() {
    let rounds: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let mut state = 0;
    let (mut loops, mut depths) = (0, 0);
    for _ in 0..rounds {
        let mut links = vec![(0, 2)];
        let mut at = 2;
        for _ in 0..OUTER_LOOPS {
            at = nest(&mut links, &mut state, at, 1);
        }
        links.push((at, 1));

        let mut successors = vec![Vec::new(); at + 1];
        let mut predecessors = vec![Vec::new(); at + 1];
        for &(from, to) in &links {
            successors[from].push(to);
            predecessors[to].push(from);
        }
        let (round_loops, round_depths) = find_loops(&successors, &predecessors);
        loops += round_loops;
        depths += round_depths;
    }
    println!("{loops} {depths}");
}
