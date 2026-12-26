# Solve a sparse system by conjugate gradient in compressed row storage.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $rows = List.repeat([], n)
	var $seed = 0.U64
	for _ in 0..<(4 * n) {
		(s, a) = next($seed)
		(t, b) = next(s)
		(u, c) = next(t)
		$seed = u
		i = a % n
		j = b % n
		weight = fraction(c)
		if i != j {
			$rows = $rows.update(i, |row| row.append((j, -weight)))?
			$rows = $rows.update(j, |row| row.append((i, -weight)))?
		}
	}
	var $starts = [0.U64]
	var $columns = []
	var $values = []
	for (i, row) in $rows.iter().with_index() {
		diagonal = 1 + row.fold(0.F64, |sum, (_, v)| sum - v)
		$columns = $columns.append(i)
		$values = $values.append(diagonal)
		for (column, v) in row {
			$columns = $columns.append(column)
			$values = $values.append(v)
		}
		$starts = $starts.append($columns.len())
	}
	var $r = List.with_capacity(n)
	for _ in 0..<n {
		(s, v) = next($seed)
		$seed = s
		$r = $r.append(fraction(v))
	}
	var $p = $r
	var $x = List.repeat(0.F64, n)
	var $rr = dot($r, $r)
	for _ in 0..<20 {
		var $q = List.with_capacity(n)
		for i in 0..<n {
			start = $starts.get(i)?
			end = $starts.get(i + 1)?
			var $sum = 0.F64
			for k in start..<end {
				$sum = $sum + $values.get(k)? * $p.get($columns.get(k)?)?
			}
			$q = $q.append($sum)
		}
		alpha = $rr / dot($p, $q)
		$x = $x.map2($p, |x, p| x + alpha * p)
		$r = $r.map2($q, |r, q| r - alpha * q)
		residual = dot($r, $r)
		beta = residual / $rr
		$p = $r.map2($p, |r, p| r + beta * p)
		$rr = residual
	}
	Stdout.line!("residual ${fixed($rr.sqrt())?}\nsum ${fixed($x.sum())?}")
}

dot : List(F64), List(F64) -> F64
dot = |xs, ys| xs.map2(ys, F64.times).sum()

fraction : U64 -> F64
fraction = |r| r.shr_wrap(11).to_f64() / 9007199254740992

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}

fixed : F64 -> Try(Str, [OutOfRange])
fixed = |value| {
	sign = if value < 0 {
		"-"
	} else {
		""
	}
	scaled = (value.abs() * 1000000000).round_to_u64_try()?
	digits = (scaled % 1000000000).to_str()
	padding = "0".repeat(9 - digits.count_utf8_bytes())
	Ok("${sign}${(scaled // 1000000000).to_str()}.${padding}${digits}")
}
