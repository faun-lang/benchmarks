# Count the prime factors of generated odd 32-bit integers.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $count = 0.U64
	var $largest = 0.U64
	var $smallest = 0.U64
	for _ in 0..<n {
		(s, x) = next($seed)
		$seed = s
		var $m = x.shr_wrap(32).bitwise_or(1)
		var $small = []
		for p in [3.U64, 5, 7] {
			while $m % p == 0 {
				$small = $small.append(p)
				$m = $m // p
			}
		}
		factors = factor($m, $small)
		$count = $count + factors.len()
		$largest = $largest + factors.max().ok_or(0)
		$smallest = $smallest + factors.min().ok_or(0)
	}
	Stdout.line!("factors ${$count.to_str()}\nlargest ${$largest.to_str()}\nsmallest ${$smallest.to_str()}")
}

factor : U64, List(U64) -> List(U64)
factor = |m, found| {
	if m == 1 {
		return found
	}
	if prime(m) {
		return found.append(m)
	}
	d = rho(m, 1)
	factor(m // d, factor(d, found))
}

prime : U64 -> Bool
prime = |m| {
	var $d = m - 1
	var $s = 0.U64
	while $d % 2 == 0 {
		$d = $d // 2
		$s = $s + 1
	}
	for a in [2.U64, 7, 61] {
		if a < m {
			var $x = power(a, $d, m)
			if $x != 1 {
				for _ in 1..<$s {
					if $x == m - 1 {
						break
					}
					$x = $x * $x % m
				}
				if $x != m - 1 {
					return False
				}
			}
		}
	}
	True
}

power : U64, U64, U64 -> U64
power = |a, e, m| {
	var $base = a
	var $exp = e
	var $result = 1.U64
	while $exp > 0 {
		if $exp % 2 == 1 {
			$result = $result * $base % m
		}
		$base = $base * $base % m
		$exp = $exp // 2
	}
	$result
}

gcd : U64, U64 -> U64
gcd = |a, b| if b == 0 {
	a
} else {
	gcd(b, a % b)
}

rho : U64, U64 -> U64
rho = |m, c| {
	step = |v| (v * v + c) % m
	var $x = 2.U64
	var $y = 2.U64
	var $d = 1.U64
	while $d == 1 {
		$x = step($x)
		$y = step(step($y))
		$d = gcd($x.max($y) - $x.min($y), m)
	}
	if $d == m {
		rho(m, c + 1)
	} else {
		$d
	}
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
