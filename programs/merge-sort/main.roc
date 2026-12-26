# Merge sort a linked list of pseudorandom numbers.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $x = 1.U32
	var $list = End
	for _ in 0..<n {
		$x = $x.times_wrap(22695477).plus_wrap(1)
		$list = Link($x, $list)
	}
	sorted = sort($list, n)
	first = at(sorted, 0)
	middle = at(sorted, n // 2)
	last = at(sorted, n - 1)
	Stdout.line!("${first.to_str()} ${middle.to_str()} ${last.to_str()}")
}

Chain := [End, Link(U32, Chain)]

at : Chain, U64 -> U32
at = |list, i|
	match list {
		End => crash "Index out of bounds"
		Link(x, xs) => if i == 0 {
			x
		} else {
			at(xs, i - 1)
		}
	}

sort : Chain, U64 -> Chain
sort = |list, n|
	if n < 2 {
		list
	} else {
		half = n // 2
		(left, right) = split(list, half, End)
		merge(sort(left, half), sort(right, n - half), End)
	}

# Build prefixes backwards so each recursive call is in tail position.
reverse_onto : Chain, Chain -> Chain
reverse_onto = |prefix, rest|
	match prefix {
		End => rest
		Link(x, xs) => reverse_onto(xs, Link(x, rest))
	}

split : Chain, U64, Chain -> (Chain, Chain)
split = |list, n, prefix|
	if n == 0 {
		(reverse_onto(prefix, End), list)
	} else {
		match list {
			End => crash "Short list"
			Link(x, xs) => split(xs, n - 1, Link(x, prefix))
		}
	}

merge : Chain, Chain, Chain -> Chain
merge = |left, right, prefix|
	match (left, right) {
		(End, _) => reverse_onto(prefix, right)
		(_, End) => reverse_onto(prefix, left)
		(Link(x, xs), Link(y, ys)) =>
			if x <= y {
				merge(xs, right, Link(x, prefix))
			} else {
				merge(left, ys, Link(y, prefix))
			}
	}
