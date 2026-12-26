# Estimate the spectral norm by repeated matrix-vector products.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $u = List.repeat(1.F64, n)
	var $v = []
	for _ in 0..<10 {
		$v = multiply(multiply($u, False), True)
		$u = multiply(multiply($v, False), True)
	}
	var $uv = 0.F64
	var $vv = 0.F64
	for i in 0..<n {
		v = $v.get(i)?
		$uv = $uv + $u.get(i)? * v
		$vv = $vv + v * v
	}
	scaled = (($uv / $vv).sqrt() * 1000000000).round_to_u64_try()?
	digits = (scaled % 1000000000).to_str()
	padding = "0".repeat(9 - digits.count_utf8_bytes())
	Stdout.line!("${(scaled // 1000000000).to_str()}.${padding}${digits}")
}

element : U64, U64 -> F64
element = |i, j| 1 / ((i + j) * (i + j + 1) // 2 + i + 1).to_f64()

multiply : List(F64), Bool -> List(F64)
multiply = |vector, transpose| {
	var $out = List.with_capacity(vector.len())
	for i in 0..<vector.len() {
		sum = vector.fold_with_index(
			0.F64,
			|acc, x, j| {
				a = if transpose {
					element(j, i)
				} else {
					element(i, j)
				}
				acc + a * x
			},
		)
		$out = $out.append(sum)
	}
	$out
}
