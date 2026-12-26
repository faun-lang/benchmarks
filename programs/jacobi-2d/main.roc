# Average each grid point with its four neighbours for a hundred steps.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $a = grid(n, 2)
	var $b = grid(n, 3)
	for _ in 0..<100 {
		$b = sweep($a, $b, n)?
		$a = sweep($b, $a, n)?
	}
	mean = $a.sum() / (n * n).to_f64()
	scaled = (mean * 1000000).round_to_u64_try()?
	digits = (scaled % 1000000).to_str()
	padding = "0".repeat(6 - digits.count_utf8_bytes())
	Stdout.line!("${(scaled // 1000000).to_str()}.${padding}${digits}")
}

grid : U64, U64 -> List(F64)
grid = |n, offset| {
	var $points = List.with_capacity(n * n)
	for i in 0..<n {
		for j in 0..<n {
			$points = $points.append((i * (j + offset) + offset).to_f64() / n.to_f64())
		}
	}
	$points
}

sweep : List(F64), List(F64), U64 -> Try(List(F64), [OutOfBounds])
sweep = |src, dst, n| {
	var $out = dst
	for i in 1..<(n - 1) {
		for j in 1..<(n - 1) {
			k = i * n + j
			sum = src.get(k)? + src.get(k - 1)? + src.get(k + 1)? + src.get(k + n)? + src.get(k - n)?
			$out = $out.set(k, 0.2 * sum)?
		}
	}
	Ok($out)
}
