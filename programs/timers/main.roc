# Schedule timers in an AVL tree ordered by time and task.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $due = []
	var $queue = Empty
	for task in 0..<50000.U64 {
		time = mix(task) % 1000000
		$due = $due.append(time)
		$queue = insert($queue, { time, task })
	}
	var $now = 0.U64
	var $checksum = 0.U64
	for j in 0..<n {
		timer = first($queue)
		$now = timer.time
		$checksum = $checksum.times_wrap(31).plus_wrap(timer.task)
		r = mix(50000 + 2 * j)
		time = $now + r % 1000000 + 1
		$queue = insert(remove($queue, timer), { time, task: timer.task })
		$due = $due.set(timer.task, time)?
		s = mix(50001 + 2 * j)
		task = s.shr_wrap(32) % 50000
		later = $now + s % 1000000 + 1
		$queue = remove($queue, { time: $due.get(task)?, task })
		$queue = insert($queue, { time: later, task })
		$due = $due.set(task, later)?
	}
	Stdout.line!("${$now.to_str()} ${$checksum.to_str()}")
}

Item : { time : U64, task : U64 }

compare : Item, Item -> [Before, Same, After]
compare = |a, b| if a.time == b.time {
	a.task.order_relative_to(b.task)
} else {
	a.time.order_relative_to(b.time)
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
