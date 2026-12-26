# Apply payments and total the remaining balances.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $unpaid = Dict.empty()
	for i in 0..<n {
		$unpaid = $unpaid.insert(mix(i), i % 1000 + 1)
	}
	var $sent = n
	var $settled = 0.U64
	var $mistaken = 0.U64
	for j in 0..<(4 * n) {
		if j % 2 == 0 {
			$unpaid = $unpaid.insert(mix($sent), $sent % 1000 + 1)
			$sent = $sent + 1
		}
		r = mix(4 * n + j)
		key = mix(r % $sent)
		paid = r.shr_wrap(32) % 1000 + 1
		match $unpaid.get(key) {
			Err(_) => {
				$mistaken = $mistaken + 1
			}
			Ok(owed) => if owed > paid {
				$unpaid = $unpaid.insert(key, owed - paid)
			} else {
				$unpaid = $unpaid.remove(key)
				$settled = $settled + 1
			}
		}
	}
	(owing, checksum) = $unpaid.fold((0.U64, 0.U64), |(sum, check), key, b| (sum + b, check.plus_wrap(key.times_wrap(b))))
	Stdout.line!("settled ${$settled.to_str()}\nmistaken ${$mistaken.to_str()}\nunpaid ${$unpaid.len().to_str()}\nowing ${owing.to_str()} ${checksum.to_str()}")
}

mix : U64 -> U64
mix = |i| {
	z = i.plus_wrap(0x9e3779b97f4a7c15)
	a = z.bitwise_xor(z.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	b.bitwise_xor(b.shr_wrap(31))
}
