# Count prefix reversals for each permutation.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $order = List.with_capacity(n)
	for i in 0..<n {
		$order = $order.append(i)
	}
	var $turns = List.repeat(0.U64, n)
	var $checksum = 0.I64
	var $sign = 1.I64
	var $most = 0.I64
	while True {
		count = flips($order)?
		$checksum = $checksum + $sign * count
		$sign = -$sign
		$most = $most.max(count)

		var $i = 1.U64
		while $i < n {
			first = $order.first()?
			for j in 0..<$i {
				next = $order.get(j + 1)?
				$order = $order.set(j, next)?
			}
			$order = $order.set($i, first)?
			turned = $turns.get($i)? + 1
			if turned <= $i {
				$turns = $turns.set($i, turned)?
				break
			}
			$turns = $turns.set($i, 0)?
			$i = $i + 1
		}
		if $i >= n {
			break
		}
	}
	Stdout.line!("${$checksum.to_str()}\nPfannkuchen(${n.to_str()}) = ${$most.to_str()}")
}

flips = |order| {
	var $work = order
	var $count = 0.I64
	while True {
		k = $work.first()?
		if k == 0 {
			break
		}
		for i in 0..<((k + 1) // 2) {
			$work = $work.swap(i, k - i)?
		}
		$count = $count + 1
	}
	Ok($count)
}
