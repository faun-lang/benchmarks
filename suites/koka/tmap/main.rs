// Tmap: copy a balanced tree of the numbers 1 to n with each number increased, a thousand times, and sum each copy.
// A Rust translation of Koka's test/fip/src/tmap/tmap-std.c (Apache-2.0), changed to copy the tree a fixed
// thousand times and to sum in unsigned 32-bit numbers, which wrap where its int overflowed.

struct Node {
    data: u32,
    left: Tree,
    right: Tree,
}

type Tree = Option<Box<Node>>;

fn insert_range(start: i64, end: i64) -> Tree {
    if start > end {
        return None;
    }
    let mid = start + (end - start) / 2;
    Some(Box::new(Node {
        data: mid as u32,
        left: insert_range(start, mid - 1),
        right: insert_range(mid + 1, end),
    }))
}

// Sums the tree and frees it.
fn sum_tree(root: Tree) -> u32 {
    match root {
        None => 0,
        Some(node) => node
            .data
            .wrapping_add(sum_tree(node.left))
            .wrapping_add(sum_tree(node.right)),
    }
}

fn tmap(root: &Tree, f: fn(u32) -> u32) -> Tree {
    root.as_ref().map(|node| {
        Box::new(Node {
            left: tmap(&node.left, f),
            data: f(node.data),
            right: tmap(&node.right, f),
        })
    })
}

fn increment(x: u32) -> u32 {
    x.wrapping_add(1)
}

fn main() {
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .unwrap_or_else(|| std::process::exit(2));
    let xs = insert_range(1, n);
    let mut x: u32 = 0;
    for _ in 0..1000 {
        x = x.wrapping_add(sum_tree(tmap(&xs, increment)));
    }
    println!("total: {x}");
}
