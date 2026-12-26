# Build a search tree and report its size and height.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $tree = Empty
	for! item in Stdin.lines() {
		$tree = insert($tree, U64.from_str(item?)?, U64.order_relative_to)
	}
	Stdout.line!("size ${size($tree).to_str()}\nheight ${height($tree).to_str()}")
}

Tree(a) := [Empty, Node(Tree(a), a, Tree(a))]

insert : Tree(a), a, (a, a -> [Before, Same, After]) -> Tree(a)
insert = |tree, x, order| match tree {
	Empty => Node(Empty, x, Empty)
	Node(l, y, r) => match order(x, y) {
		Before => Node(insert(l, x, order), y, r)
		After => Node(l, y, insert(r, x, order))
		Same => tree
	}
}

size : Tree(a) -> U64
size = |tree| match tree {
	Empty => 0
	Node(l, _, r) => size(l) + 1 + size(r)
}

height : Tree(a) -> U64
height = |tree| match tree {
	Empty => 0
	Node(l, _, r) => 1 + height(l).max(height(r))
}
