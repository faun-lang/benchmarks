# Repeatedly hash a 32-byte message with SHA-256.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $digest = List.repeat(0.U8, 32)
	for _ in 0..<n {
		$digest = hash($digest)?
	}
	Stdout.line!(hex($digest))
}

hash : List(U8) -> Try(List(U8), [OutOfBounds])
hash = |message| {
	# A 32-byte message always pads to one block with bit length 256.
	block = message.append(128).concat(List.repeat(0, 29)).concat([1, 0])
	var $w = List.with_capacity(64)
	for i in 0..<16.U64 {
		word = block.sublist({ start: 4 * i, len: 4 }).fold(0.U32, |v, b| v.shl_wrap(8).bitwise_or(b.to_u32()))
		$w = $w.append(word)
	}
	for i in 16..<64.U64 {
		a = $w.get(i - 15)?
		b = $w.get(i - 2)?
		s0 = rotate(a, 7).bitwise_xor(rotate(a, 18)).bitwise_xor(a.shr_wrap(3))
		s1 = rotate(b, 17).bitwise_xor(rotate(b, 19)).bitwise_xor(b.shr_wrap(10))
		$w = $w.append($w.get(i - 16)?.plus_wrap(s0).plus_wrap($w.get(i - 7)?).plus_wrap(s1))
	}
	var $state = (initial_state.get(0)?, initial_state.get(1)?, initial_state.get(2)?, initial_state.get(3)?, initial_state.get(4)?, initial_state.get(5)?, initial_state.get(6)?, initial_state.get(7)?)
	for (i, k) in round_constants.iter().with_index() {
		(a, b, c, d, e, f, g, h) = $state
		s1 = rotate(e, 6).bitwise_xor(rotate(e, 11)).bitwise_xor(rotate(e, 25))
		choice = e.bitwise_and(f).bitwise_xor(e.bitwise_not().bitwise_and(g))
		t = h.plus_wrap(s1).plus_wrap(choice).plus_wrap(k).plus_wrap($w.get(i)?)
		s0 = rotate(a, 2).bitwise_xor(rotate(a, 13)).bitwise_xor(rotate(a, 22))
		majority = a.bitwise_and(b).bitwise_xor(a.bitwise_and(c)).bitwise_xor(b.bitwise_and(c))
		$state = (t.plus_wrap(s0).plus_wrap(majority), a, b, c, d.plus_wrap(t), e, f, g)
	}
	(a, b, c, d, e, f, g, h) = $state
	digest = initial_state.map2([a, b, c, d, e, f, g, h], U32.plus_wrap)
	Ok(digest.join_map(|x| [x.shr_wrap(24).to_u8_wrap(), x.shr_wrap(16).to_u8_wrap(), x.shr_wrap(8).to_u8_wrap(), x.to_u8_wrap()]))
}

round_constants : List(U32)
round_constants = [
	0x428a2f98,
	0x71374491,
	0xb5c0fbcf,
	0xe9b5dba5,
	0x3956c25b,
	0x59f111f1,
	0x923f82a4,
	0xab1c5ed5,
	0xd807aa98,
	0x12835b01,
	0x243185be,
	0x550c7dc3,
	0x72be5d74,
	0x80deb1fe,
	0x9bdc06a7,
	0xc19bf174,
	0xe49b69c1,
	0xefbe4786,
	0x0fc19dc6,
	0x240ca1cc,
	0x2de92c6f,
	0x4a7484aa,
	0x5cb0a9dc,
	0x76f988da,
	0x983e5152,
	0xa831c66d,
	0xb00327c8,
	0xbf597fc7,
	0xc6e00bf3,
	0xd5a79147,
	0x06ca6351,
	0x14292967,
	0x27b70a85,
	0x2e1b2138,
	0x4d2c6dfc,
	0x53380d13,
	0x650a7354,
	0x766a0abb,
	0x81c2c92e,
	0x92722c85,
	0xa2bfe8a1,
	0xa81a664b,
	0xc24b8b70,
	0xc76c51a3,
	0xd192e819,
	0xd6990624,
	0xf40e3585,
	0x106aa070,
	0x19a4c116,
	0x1e376c08,
	0x2748774c,
	0x34b0bcb5,
	0x391c0cb3,
	0x4ed8aa4a,
	0x5b9cca4f,
	0x682e6ff3,
	0x748f82ee,
	0x78a5636f,
	0x84c87814,
	0x8cc70208,
	0x90befffa,
	0xa4506ceb,
	0xbef9a3f7,
	0xc67178f2,
]

initial_state : List(U32)
initial_state = [
	0x6a09e667,
	0xbb67ae85,
	0x3c6ef372,
	0xa54ff53a,
	0x510e527f,
	0x9b05688c,
	0x1f83d9ab,
	0x5be0cd19,
]

rotate : U32, U8 -> U32
rotate = |x, k| x.shr_wrap(k).bitwise_or(x.shl_wrap(32 - k))

hex : List(U8) -> Str
hex = |bytes| {
	digits = "0123456789abcdef".to_utf8()
	text = bytes.join_map(|b| [digits.get((b // 16).to_u64()).ok_or(0), digits.get((b % 16).to_u64()).ok_or(0)])
	Str.from_utf8(text).ok_or("")
}
