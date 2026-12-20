// Binary trees: build perfect binary trees and count their nodes, each node in a Box.

struct Node {
    children: Option<(Box<Node>, Box<Node>)>,
}

impl Node {
    fn tree(depth: u32) -> Box<Node> {
        let children = (depth > 0).then(|| (Node::tree(depth - 1), Node::tree(depth - 1)));
        Box::new(Node { children })
    }

    fn count(&self) -> u64 {
        match &self.children {
            None => 1,
            Some((left, right)) => 1 + left.count() + right.count(),
        }
    }
}

fn main() {
    let min_depth = 4;
    let n: u32 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(10);
    let max_depth = n.max(min_depth + 2);

    let stretch = Node::tree(max_depth + 1);
    println!(
        "stretch tree of depth {}\t check: {}",
        max_depth + 1,
        stretch.count()
    );
    drop(stretch);

    let long_lived = Node::tree(max_depth);
    for depth in (min_depth..=max_depth).step_by(2) {
        let trees = 1u64 << (max_depth - depth + min_depth);
        let nodes: u64 = (0..trees).map(|_| Node::tree(depth).count()).sum();
        println!("{trees}\t trees of depth {depth}\t check: {nodes}");
    }
    println!(
        "long lived tree of depth {max_depth}\t check: {}",
        long_lived.count()
    );
}
