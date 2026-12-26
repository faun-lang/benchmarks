# Apply monthly deposits and interest to a dictionary of accounts.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $accounts = Dict.empty()
	for i in 0..<n {
		$accounts = $accounts.insert(mix(i), 100 * (i % 1000 + 1))
	}
	d = n // 100
	for m in 0..<120.U64 {
		for k in 0..<d {
			r = mix(n + m * d + k)
			amount = r.shr_wrap(32) % 10000 + 1
			$accounts = $accounts.update(mix(r % n), |old| Ok(old.ok_or(0) + amount))
		}
		$accounts = $accounts.map(|_, b| b + b // 1000)
	}
	(total, checksum) = $accounts.fold((0.U64, 0.U64), |(sum, check), key, b| (sum + b, check.plus_wrap(key.times_wrap(b))))
	Stdout.line!("accounts ${$accounts.len().to_str()}\ntotal ${total.to_str()}\nchecksum ${checksum.to_str()}")
}

mix : U64 -> U64
mix = |i| {
	z = i.plus_wrap(0x9e3779b97f4a7c15)
	a = z.bitwise_xor(z.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	b.bitwise_xor(b.shr_wrap(31))
}
