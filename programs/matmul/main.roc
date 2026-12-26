# Multiply two square matrices by adding scaled rows.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	a = matrix(n)
	b = matrix(n)
	var $c = List.repeat(0.F64, n * n)
	for i in 0..<n {
		for k in 0..<n {
			for j in 0..<n {
				value = $c.get(i * n + j)? + a.get(i * n + k)? * b.get(k * n + j)?
				$c = $c.set(i * n + j, value)?
			}
		}
	}
	middle = $c.get(n // 2 * n + n // 2)?
	sign = if middle < 0 {
		"-"
	} else {
		""
	}
	scaled = (middle.abs() * 1000000).round_to_u64_try()?
	digits = (scaled % 1000000).to_str()
	padding = "0".repeat(6 - digits.count_utf8_bytes())
	Stdout.line!("${sign}${(scaled // 1000000).to_str()}.${padding}${digits}")
}

matrix : U64 -> List(F64)
matrix = |n| {
	scale = 1 / n.to_f64() / n.to_f64()
	var $values = List.with_capacity(n * n)
	for i in 0..<n {
		for j in 0..<n {
			value = scale * (i.to_f64() - j.to_f64()) * (i + j).to_f64()
			$values = $values.append(value)
		}
	}
	$values
}
