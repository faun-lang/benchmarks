// Merge sort: sort a linked list of random numbers by merging sorted halves.

struct Node {
    value: u32,
    next: List,
}

type List = Option<Box<Node>>;

fn merge(mut left: List, mut right: List) -> List {
    let mut head = None;
    let mut tail = &mut head;
    while let (Some(l), Some(r)) = (&left, &right) {
        let smaller = if l.value <= r.value {
            &mut left
        } else {
            &mut right
        };
        let mut node = smaller.take().unwrap();
        *smaller = node.next.take();
        tail = &mut tail.insert(node).next;
    }
    *tail = left.or(right);
    head
}

fn sort(mut list: List, length: usize) -> List {
    if length < 2 {
        return list;
    }
    let mut last = list.as_mut().unwrap();
    for _ in 1..length / 2 {
        last = last.next.as_mut().unwrap();
    }
    let right = last.next.take();
    merge(sort(list, length / 2), sort(right, length - length / 2))
}

fn main() {
    let length: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut list = None;
    let mut random: u32 = 1;
    for _ in 0..length {
        random = random.wrapping_mul(22695477).wrapping_add(1);
        list = Some(Box::new(Node {
            value: random,
            next: list,
        }));
    }
    list = sort(list, length);
    let smallest = list.as_ref().unwrap().value;
    let (mut middle, mut largest) = (0, 0);
    // Taking the list apart a node at a time, since dropping it whole would recurse once per node.
    let mut i = 0;
    while let Some(node) = list {
        if i == length / 2 {
            middle = node.value;
        }
        largest = node.value;
        list = node.next;
        i += 1;
    }
    println!("{smallest} {middle} {largest}");
}
