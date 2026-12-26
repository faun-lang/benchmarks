# Insert descending keys into a left-leaning red-black tree.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $tree = Empty
	for i in 0..<n {
		key = n - i - 1
		$tree = match insert($tree, key, key % 10 == 0) {
			Node(_, l, k, v, r) => Node(Black, l, k, v, r)
			Empty => Empty
		}
	}
	(count, height) = stats($tree)
	Stdout.line!("${count.to_str()} ${height.to_str()}")
}

Color : [Red, Black]

Tree := [Empty, Node(Color, Tree, U64, Bool, Tree)]

insert : Tree, U64, Bool -> Tree
insert = |tree, key, value|
	match tree {
		Empty => Node(Red, Empty, key, value, Empty)
		Node(color, left, k, v, right) => {
			updated = if key < k {
				Node(color, insert(left, key, value), k, v, right)
			} else if key > k {
				Node(color, left, k, v, insert(right, key, value))
			} else {
				Node(color, left, k, value, right)
			}
			fix(updated)
		}
	}

fix : Tree -> Tree
fix = |tree| {
	leaning = match tree {
		Node(_, Node(Red, _, _, _, _), _, _, _) => tree
		Node(c, a, k, v, Node(Red, b, j, w, d)) => Node(c, Node(Red, a, k, v, b), j, w, d)
		_ => tree
	}
	balanced = match leaning {
		Node(c, Node(Red, Node(Red, a, i, u, b), j, w, d), k, v, e) =>
			Node(c, Node(Red, a, i, u, b), j, w, Node(Red, d, k, v, e))
		_ => leaning
	}
	match balanced {
		Node(_, Node(Red, a, i, u, b), j, w, Node(Red, d, k, v, e)) =>
			Node(Red, Node(Black, a, i, u, b), j, w, Node(Black, d, k, v, e))
		_ => balanced
	}
}

stats : Tree -> (U64, U64)
stats = |tree|
	match tree {
		Empty => (0, 0)
		Node(_, left, _, value, right) => {
			(lc, lh) = stats(left)
			(rc, rh) = stats(right)
			(
				lc + rc + (
					if value {
						1
					} else {
						0
					}
				),
				1 + lh.max(rh),
			)
		}
	}
