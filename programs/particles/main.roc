# Advance particles under gravity with elastic bounces.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 42.U64
	var $particles = List.with_capacity(n)
	for _ in 0..<n {
		(s, r) = next($seed)
		$seed = s
		pos = |shift| (r.shr_wrap(shift) % 1024).to_f64()
		vel = |shift| ((r.shr_wrap(shift) % 256).to_f64() - 128) / 16
		$particles = $particles.append({ x: pos(0), y: pos(10), z: pos(20), vx: vel(30), vy: vel(38), vz: vel(46) })
	}
	for _ in 0..<1000 {
		$particles = $particles.map(advance)
	}
	var $positions = 0.I64
	var $speeds = 0.I64
	for p in $particles {
		$positions = $positions + ((p.x + p.y + p.z) * 16).round_to_i64_try()?
		$speeds = $speeds + ((p.vx + p.vy + p.vz) * 16).round_to_i64_try()?
	}
	Stdout.line!("${$positions.to_str()} ${$speeds.to_str()}")
}

Particle : { x : F64, y : F64, z : F64, vx : F64, vy : F64, vz : F64 }

advance : Particle -> Particle
advance = |p| {
	vy = p.vy - 0.0625
	y = p.y + vy
	{
		..p,
		x: p.x + p.vx,
		y: y.abs(),
		z: p.z + p.vz,
		vy: if y < 0 {
			-vy
		} else {
			vy
		},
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
