# Insert, remove and visit key ranges in an AVL tree.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $tree = Empty
	for i in 0..<n {
		$tree = insert($tree, { key: mix(i), value: i })
	}
	for j in 0..<n {
		$tree = remove($tree, { key: mix(mix(3 * n + j) % n), value: 0 })
		$tree = insert($tree, { key: mix(n + j), value: n + j })
	}
	var $found = (0.U64, 0.U64)
	for j in 0..<n {
		$found = lookup($tree, mix(mix(4 * n + j) % (3 * n)), $found)
	}
	(count, sum) = $found
	Stdout.line!("found ${count.to_str()} ${sum.to_str()}")?
	largest = 0xffffffffffffffff.U64
	width = largest // n * 10
	var $ranges = (0.U64, 0.U64)
	for j in 0..<(n // 4) {
		low = mix(5 * n + j) % (largest - width)
		$ranges = visit($tree, low, low + width, $ranges)
	}
	(hits, subtotal) = $ranges
	Stdout.line!("in ranges ${hits.to_str()} ${subtotal.to_str()}")?
	var $result = (0.U64, 0.U64)
	for _ in 0..<10 {
		(_, previous) = $result
		$result = walk($tree, (0, previous))
	}
	(size, checksum) = $result
	Stdout.line!("walked ${size.to_str()} ${checksum.to_str()}")
}

Item : { key : U64, value : U64 }

compare : Item, Item -> [Before, Same, After]
compare = |a, b| a.key.order_relative_to(b.key)

Total : (U64, U64)

add : Total, U64 -> Total
add = |(count, sum), v| (count + 1, sum + v)

lookup : Tree, U64, Total -> Total
lookup = |tree, key, total| match tree {
	Empty => total
	Node(_, l, x, r) => if key < x.key {
		lookup(l, key, total)
	} else if key > x.key {
		lookup(r, key, total)
	} else {
		add(total, x.value)
	}
}

visit : Tree, U64, U64, Total -> Total
visit = |tree, low, high, total| match tree {
	Empty => total
	Node(_, l, x, r) => if x.key < low {
		visit(r, low, high, total)
	} else if x.key >= high {
		visit(l, low, high, total)
	} else {
		visit(r, low, high, add(visit(l, low, high, total), x.value))
	}
}

walk : Tree, Total -> Total
walk = |tree, total| match tree {
	Empty => total
	Node(_, l, x, r) => {
		(count, sum) = walk(l, total)
		walk(r, (count + 1, sum.times_wrap(31).plus_wrap(x.value)))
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
		Same => node(l, item, r)
	}
}

first : Tree -> Item
first = |tree| match tree {
	Empty => crash "Empty tree"
	Node(_, Empty, x, _) => x
	Node(_, l, _, _) => first(l)
}

remove : Tree, Item -> Tree
remove = |tree, item| match tree {
	Empty => Empty
	Node(_, l, x, r) => match compare(item, x) {
		Before => balance(remove(l, item), x, r)
		After => balance(l, x, remove(r, item))
		Same => match (l, r) {
			(Empty, _) => r
			(_, Empty) => l
			_ => {
				successor = first(r)
				balance(l, successor, remove(r, successor))
			}
		}
	}
}

mix : U64 -> U64
mix = |i| {
	z = i.plus_wrap(0x9e3779b97f4a7c15)
	a = z.bitwise_xor(z.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	b.bitwise_xor(b.shr_wrap(31))
}
