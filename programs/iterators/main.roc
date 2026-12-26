# Filter, transform and sum ten ranges of mixed integers.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $totals = { count: 0.U64, sum: 0.U64, largest: 0.U64 }
	for r in 0..<10.U64 {
		start = r * n
		$totals = (start..<(start + n)).iter()
			.map(|i| mix(i) % 1000)
			.keep_if(|a| a % 3 != 0)
			.map(|a| a * a)
			.with_index()
			.keep_if(|(k, _)| k % 2 == 0)
			.map(|(k, b)| b + k)
			.fold($totals, |t, c| { count: t.count + 1, sum: t.sum.plus_wrap(c), largest: t.largest.max(c) })
	}
	Stdout.line!("count ${$totals.count.to_str()}\nsum ${$totals.sum.to_str()}\nlargest ${$totals.largest.to_str()}")
}

mix : U64 -> U64
mix = |i| {
	z = i.plus_wrap(0x9e3779b97f4a7c15)
	a = z.bitwise_xor(z.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	b.bitwise_xor(b.shr_wrap(31))
}
