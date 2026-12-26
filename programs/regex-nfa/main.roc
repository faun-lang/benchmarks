# Match generated lines with a Thompson NFA.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $state = 0.U64
	var $count = 0.U64
	var $sum = 0.U64
	for i in 0..<n {
		(s, r) = next($state)
		$state = s
		var $line = []
		for j in 0..<64.U64 {
			$line = $line.append('a' + (r.plus_wrap(7 * j) % 26).to_u8_wrap())
		}
		entry = entries.get(r.shr_wrap(8) % 8)?
		start = r.shr_wrap(16) % 32
		for (k, b) in entry.iter().with_index() {
			$line = $line.set(start + k, b)?
		}
		if matches($line) {
			$count = $count + 1
			$sum = $sum + i
		}
	}
	Stdout.line!("${$count.to_str()} ${$sum.to_str()}")
}

add : List(U64), U64 -> List(U64)
add = |states, i| match program.get(i).ok_or(Match) {
	Split(a, b) => add(add(states, a), b)
	Jump(a) => add(states, a)
	_ => if states.contains(i) {
		states
	} else {
		states.append(i)
	}
}

matches : List(U8) -> Bool
matches = |line| {
	var $states = add([], 0)
	for b in line {
		var $new = []
		for i in $states {
			match program.get(i).ok_or(Match) {
				Match => {
					return True
				}
				ByteRange(lo, hi) => if b >= lo and b <= hi {
					$new = add($new, i + 1)
				}
				_ => {}
			}
		}
		$states = $new
	}
	$states.contains(28)
}

Inst : [ByteRange(U8, U8), Split(U64, U64), Jump(U64), Match]

program : List(Inst)
program = [
	Split(1, 3),
	ByteRange(0, 255),
	Jump(0),
	Split(4, 8),
	ByteRange('e', 'e'),
	ByteRange('r', 'r'),
	ByteRange('r', 'r'),
	Jump(12),
	ByteRange('w', 'w'),
	ByteRange('a', 'a'),
	ByteRange('r', 'r'),
	ByteRange('n', 'n'),
	ByteRange('0', '9'),
	Split(12, 14),
	ByteRange(':', ':'),
	ByteRange('a', 'z'),
	Split(15, 17),
	Split(18, 21),
	ByteRange('d', 'd'),
	ByteRange('x', 'x'),
	Jump(23),
	ByteRange('v', 'v'),
	ByteRange('k', 'k'),
	Split(24, 26),
	ByteRange('0', '9'),
	Jump(27),
	ByteRange('a', 'f'),
	Split(23, 28),
	Match,
]

entries : List(List(U8))
entries = [
	"err42:shddx3f",
	"warn7:qvk0a",
	"err:shddx3f",
	"note42:shddx3f",
	"warn13_shddx3f",
	"err5:shdgl3f",
	"warn99:vk",
	"err1:abvkf",
].map(Str.to_utf8)

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
