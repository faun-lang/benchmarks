# Combine each order by product before applying three-for-two prices.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $products = 0.U64
	var $free = 0.U64
	var $total = 0.U64
	for i in 0..<n {
		var $order = Dict.empty()
		for j in 1..=(mix(9 * i) % 8 + 1) {
			r = mix(9 * i + j)
			quantity = r.shr_wrap(32) % 3 + 1
			$order = $order.update(r % 30, |old| Ok(old.ok_or(0) + quantity))
		}
		for (product, q) in $order.iter() {
			$products = $products + 1
			$free = $free + q // 3
			$total = $total + (q - q // 3) * (99 + 50 * product)
		}
	}
	Stdout.line!("products ${$products.to_str()}\nfree ${$free.to_str()}\ntotal ${$total.to_str()}")
}

mix : U64 -> U64
mix = |i| {
	z = i.plus_wrap(0x9e3779b97f4a7c15)
	a = z.bitwise_xor(z.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	b.bitwise_xor(b.shr_wrap(31))
}
