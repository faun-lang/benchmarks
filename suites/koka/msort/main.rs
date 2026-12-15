// Msort: sort a hundred linked lists of random numbers with Haskell's merge sort, each from a seed of its own.
// A Rust translation of Koka's test/fip/src/msort/msort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort a fixed hundred lists, round i's made from seed i, to hold unsigned 32-bit numbers, and to keep the runs in a vector.

struct Node {
    value: u32,
    next: List,
}

type List = Option<Box<Node>>;

fn rand_list(n: usize, mut seed: u32) -> List {
    let mut head = None;
    let mut tail = &mut head;
    for _ in 0..n {
        seed = seed.wrapping_mul(22695477).wrapping_add(1);
        let node = tail.insert(Box::new(Node {
            value: seed,
            next: None,
        }));
        tail = &mut node.next;
    }
    head
}

fn reverse(mut list: List) -> List {
    let mut done = None;
    while let Some(mut node) = list {
        list = node.next.take();
        node.next = done;
        done = Some(node);
    }
    done
}

// Copies the list into runs: each strictly descending run is reversed as it is
// copied, and each ascending one is copied backwards and then reversed.
fn sequences(xs: &List) -> Vec<List> {
    let mut runs = Vec::new();
    let mut rest = xs.as_deref();
    while let Some(a) = rest {
        let mut chain = Box::new(Node {
            value: a.value,
            next: None,
        });
        let mut b = a.next.as_deref();
        let descending = matches!(b, Some(b) if a.value > b.value);
        while let Some(node) = b {
            if descending != (chain.value > node.value) {
                break;
            }
            chain = Box::new(Node {
                value: node.value,
                next: Some(chain),
            });
            b = node.next.as_deref();
        }
        runs.push(if descending {
            Some(chain)
        } else {
            reverse(Some(chain))
        });
        rest = b;
    }
    runs
}

fn merge(mut xs: List, mut ys: List) -> List {
    let mut head = None;
    let mut tail = &mut head;
    loop {
        match (xs, ys) {
            (Some(mut x), Some(mut y)) => {
                let node = if x.value > y.value {
                    ys = y.next.take();
                    xs = Some(x);
                    y
                } else {
                    xs = x.next.take();
                    ys = Some(y);
                    x
                };
                tail = &mut tail.insert(node).next;
            }
            (rest_x, rest_y) => {
                *tail = rest_x.or(rest_y);
                return head;
            }
        }
    }
}

fn merge_pairs(runs: Vec<List>) -> Vec<List> {
    let mut merged = Vec::with_capacity(runs.len() / 2 + 1);
    let mut runs = runs.into_iter();
    while let Some(a) = runs.next() {
        merged.push(match runs.next() {
            Some(b) => merge(a, b),
            None => a,
        });
    }
    merged
}

fn merge_all(mut runs: Vec<List>) -> List {
    while runs.len() > 1 {
        runs = merge_pairs(runs);
    }
    runs.pop().flatten()
}

fn last(mut list: &List, mut fallback: u32) -> u32 {
    while let Some(node) = list {
        fallback = node.value;
        list = &node.next;
    }
    fallback
}

// Frees a list a node at a time, where dropping it would recurse once a node.
fn destroy(mut list: List) {
    while let Some(mut node) = list {
        list = node.next.take();
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: msort SIZE");
    let mut total: u32 = 0;
    for i in 1..=100 {
        let xs = rand_list(n, i);
        let ys = merge_all(sequences(&xs));
        total = total.wrapping_add(last(&ys, 0));
        destroy(ys);
        destroy(xs);
    }
    println!("total: {total}");
}
