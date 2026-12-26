# Index the lines containing each word in an AVL tree.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $index = Empty
	for! (i, item) in Stdin.lines().with_index() {
		for word in words(item?) {
			$index = insert($index, { word, lines: [i + 1] })
		}
	}
	print_tree!($index)?
	var $best = ""
	var $most = 0.U64
	for a in "abcdefghijklmnopqrstuvwxyz".iter_utf8() {
		for b in "abcdefghijklmnopqrstuvwxyz".iter_utf8() {
			low = Str.from_utf8([a, b])?
			high = Str.from_utf8([a, b + 1])?
			count = starting($index, low, high)
			if count > $most {
				$most = count
				$best = low
			}
		}
	}
	Stdout.line!("most start with ${$best}: ${$most.to_str()}")
}

Item : { word : Str, lines : List(U64) }

compare : Item, Item -> [Before, Same, After]
compare = |a, b| alphabetical(a.word, b.word)

starting : Tree, Str, Str -> U64
starting = |tree, low, high| match tree {
	Empty => 0
	Node(_, l, x, r) => if alphabetical(x.word, low) == Before {
		starting(r, low, high)
	} else if alphabetical(x.word, high) != Before {
		starting(l, low, high)
	} else {
		starting(l, low, high) + 1 + starting(r, low, high)
	}
}

print_tree! = |tree| {
	root : Tree
	root = tree
	match root {
		Empty => Ok({})
		Node(_, l, x, r) => {
			print_tree!(l)?
			lines = Str.join_with(x.lines.map(U64.to_str), " ")
			Stdout.line!("${x.word} ${lines}")?
			print_tree!(r)
		}
	}
}

Tree := [Empty, Node(U64, Tree, Item, Tree)]

height : Tree -> U64
height = |tree| match tree {
	Empty => 0
	Node(h, _, _, _) => h
}

node : Tree, Item, Tree -> Tree
node = |l, x, r| Node(1 + height(l).max(height(r)), l, x, r)

balance : Tree, Item, Tree -> Tree
balance = |l, x, r| {
	if height(l) > height(r) + 1 {
		match l {
			Node(_, a, y, b) => {
				if height(b) > height(a) {
					match b {
						Node(_, c, z, d) => {
							return node(node(a, y, c), z, node(d, x, r))
						}
						Empty => {}
					}
				}
				return node(a, y, node(b, x, r))
			}
			Empty => {}
		}
	}
	if height(r) > height(l) + 1 {
		match r {
			Node(_, a, y, b) => {
				if height(a) > height(b) {
					match a {
						Node(_, c, z, d) => {
							return node(node(l, x, c), z, node(d, y, b))
						}
						Empty => {}
					}
				}
				return node(node(l, x, a), y, b)
			}
			Empty => {}
		}
	}
	node(l, x, r)
}

insert : Tree, Item -> Tree
insert = |tree, item| match tree {
	Empty => node(Empty, item, Empty)
	Node(_, l, x, r) => match compare(item, x) {
		Before => balance(insert(l, item), x, r)
		After => balance(l, x, insert(r, item))
		Same => if x.lines.last() == item.lines.last() {
			tree
		} else {
			node(l, { ..x, lines: x.lines.concat(item.lines) }, r)
		}
	}
}

alphabetical : Str, Str -> [Before, Same, After]
alphabetical = |a, b| {
	left = a.to_utf8()
	right = b.to_utf8()
	for i in 0..<left.len().min(right.len()) {
		x = left.get(i).ok_or(0)
		y = right.get(i).ok_or(0)
		if x != y {
			return x.order_relative_to(y)
		}
	}
	left.len().order_relative_to(right.len())
}

words : Str -> List(Str)
words = |line| line.with_ascii_lowercased().to_utf8()
	.split_if(|c| c < 128 and (c < 'a' or c > 'z'))
	.drop_if(List.is_empty)
	.map(|bytes| Str.from_utf8(bytes).ok_or(""))
