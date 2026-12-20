// Rbtree: insert keys into a left-leaning red-black tree, then count the true values.

struct Node {
    key: u32,
    value: bool,
    red: bool,
    left: Tree,
    right: Tree,
}

type Tree = Option<Box<Node>>;

fn is_red(tree: &Tree) -> bool {
    tree.as_ref().is_some_and(|node| node.red)
}

fn rotate_left(mut node: Box<Node>) -> Box<Node> {
    let mut right = node.right.take().unwrap();
    node.right = right.left.take();
    right.red = node.red;
    node.red = true;
    right.left = Some(node);
    right
}

fn rotate_right(mut node: Box<Node>) -> Box<Node> {
    let mut left = node.left.take().unwrap();
    node.left = left.right.take();
    left.red = node.red;
    node.red = true;
    left.right = Some(node);
    left
}

fn insert(tree: Tree, key: u32, value: bool) -> Box<Node> {
    let Some(mut node) = tree else {
        return Box::new(Node {
            key,
            value,
            red: true,
            left: None,
            right: None,
        });
    };
    if key < node.key {
        node.left = Some(insert(node.left.take(), key, value));
    } else if key > node.key {
        node.right = Some(insert(node.right.take(), key, value));
    } else {
        node.value = value;
    }

    if is_red(&node.right) && !is_red(&node.left) {
        node = rotate_left(node);
    }
    if is_red(&node.left) && is_red(&node.left.as_ref().unwrap().left) {
        node = rotate_right(node);
    }
    if is_red(&node.left) && is_red(&node.right) {
        node.red = true;
        node.left.as_mut().unwrap().red = false;
        node.right.as_mut().unwrap().red = false;
    }
    node
}

fn count(tree: &Tree) -> u64 {
    tree.as_ref().map_or(0, |node| {
        node.value as u64 + count(&node.left) + count(&node.right)
    })
}

fn height(tree: &Tree) -> u32 {
    tree.as_ref()
        .map_or(0, |node| 1 + height(&node.left).max(height(&node.right)))
}

fn main() {
    let n: u32 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut tree = None;
    for key in (0..n).rev() {
        let mut root = insert(tree, key, key % 10 == 0);
        root.red = false;
        tree = Some(root);
    }
    println!("{} {}", count(&tree), height(&tree));
}
