# Build and count temporary trees while retaining one long-lived tree.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	depth = n.max(6)
	stretch = count(build(depth + 1))
	Stdout.line!("stretch tree of depth ${(depth + 1).to_str()}\t check: ${stretch.to_str()}")?
	long_lived = build(depth)
	var $d = 4.U64
	while $d <= depth {
		times = (1.U64).shl_wrap((depth - $d + 4).to_u8_wrap())
		var $total = 0.U64
		for _ in 0..<times {
			$total = $total + count(build($d))
		}
		Stdout.line!("${times.to_str()}\t trees of depth ${$d.to_str()}\t check: ${$total.to_str()}")?
		$d = $d + 2
	}
	Stdout.line!("long lived tree of depth ${depth.to_str()}\t check: ${count(long_lived).to_str()}")
}

Tree := [Empty, Node(Tree, Tree)]

build : U64 -> Tree
build = |depth|
	if depth == 0 {
		Node(Empty, Empty)
	} else {
		Node(build(depth - 1), build(depth - 1))
	}

count : Tree -> U64
count = |tree|
	match tree {
		Empty => 0
		Node(left, right) => 1 + count(left) + count(right)
	}
