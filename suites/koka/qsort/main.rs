// Qsort: sort a linked list of random numbers a hundred times with quicksort.
// A Rust translation of Koka's test/fip/src/qsort/qsort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort the list a fixed hundred times, to hold unsigned 32-bit numbers, and to sort a copy by relinking its nodes.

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

fn copy(mut list: &List) -> List {
    let mut head = None;
    let mut tail = &mut head;
    while let Some(node) = list {
        let copied = tail.insert(Box::new(Node {
            value: node.value,
            next: None,
        }));
        tail = &mut copied.next;
        list = &node.next;
    }
    head
}

// Sorts the list and puts it in front of `sorted`, all of whose numbers are
// at least as large as its own.
fn quicksort(xs: List, sorted: List) -> List {
    let Some(mut pivot) = xs else {
        return sorted;
    };
    let mut rest = pivot.next.take();
    let mut lo = None;
    let mut hi = None;
    let mut lo_tail = &mut lo;
    let mut hi_tail = &mut hi;
    while let Some(mut node) = rest {
        rest = node.next.take();
        if node.value < pivot.value {
            lo_tail = &mut lo_tail.insert(node).next;
        } else {
            hi_tail = &mut hi_tail.insert(node).next;
        }
    }
    pivot.next = quicksort(hi, sorted);
    quicksort(lo, Some(pivot))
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
        .unwrap_or_else(|| std::process::exit(2));
    let xs = rand_list(n, 13);
    let mut total: u32 = 0;
    for _ in 0..100 {
        let ys = quicksort(copy(&xs), None);
        total = total.wrapping_add(last(&ys, 0));
        destroy(ys);
    }
    println!("total: {total}");
    destroy(xs);
}
