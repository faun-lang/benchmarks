# Detect aircraft collisions by grouping motion segments into voxels.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	depth = n.to_f64() / 50
	var $seed = 42.U64
	var $planes = List.with_capacity(n)
	for _ in 0..<n {
		(s1, x) = uniform($seed)
		(s2, y) = uniform(s1)
		(s3, z) = uniform(s2)
		(s4, vx) = uniform(s3)
		(s5, vy) = uniform(s4)
		(s6, vz) = uniform(s5)
		$seed = s6
		position = { x: x * 1000, y: y * depth, z: z * 10 }
		velocity = { x: 2 * vx - 1, y: 2 * vy - 1, z: 0.2 * vz - 0.1 }
		$planes = $planes.append({ position, velocity })
	}
	var $entries = 0.U64
	var $pairs = 0.U64
	var $collisions = 0.U64
	for _ in 0..<100 {
		var $motions = List.with_capacity(n)
		var $moved = List.with_capacity(n)
		for plane in $planes {
			p = plane.position
			v = plane.velocity
			(x, vx) = fly(p.x, v.x, 1000)
			(y, vy) = fly(p.y, v.y, depth)
			(z, vz) = fly(p.z, v.z, 10)
			position = { x, y, z }
			$moved = $moved.append({ position, velocity: { x: vx, y: vy, z: vz } })
			$motions = $motions.append({ start: p, end: position })
		}
		$planes = $moved
		var $voxels = Dict.empty()
		for (i, m) in $motions.iter().with_index() {
			(x0, x1) = bounds(m.start.x, m.end.x)
			(y0, y1) = bounds(m.start.y, m.end.y)
			for x in x0..=x1 {
				for y in y0..=y1 {
					if touches(m, x, y) {
						$voxels = $voxels.update((x, y), |old| Ok(old.ok_or([]).append(i)))
					}
				}
			}
		}
		for (_, ids) in $voxels.iter() {
			$entries = $entries + ids.len()
			for (i, id) in ids.iter().with_index() {
				for j in (i + 1)..<ids.len() {
					$pairs = $pairs + 1
					if collide($motions.get(id)?, $motions.get(ids.get(j)?)?) {
						$collisions = $collisions + 1
					}
				}
			}
		}
	}
	Stdout.line!("${$entries.to_str()} ${$pairs.to_str()} ${$collisions.to_str()}")
}

Vec : { x : F64, y : F64, z : F64 }

Motion : { start : Vec, end : Vec }

uniform : U64 -> (U64, F64)
uniform = |seed| {
	(s, r) = next(seed)
	(s, r.shr_wrap(11).to_f64() / 9007199254740992)
}

fly : F64, F64, F64 -> (F64, F64)
fly = |p, v, limit| {
	x = p + v
	if x < 0 {
		(-x, -v)
	} else if x > limit {
		(limit - (x - limit), -v)
	} else {
		(x, v)
	}
}

bounds : F64, F64 -> (I64, I64)
bounds = |a, b| (((a.min(b) - 0.5) / 2).floor_to_i64_try().ok_or(0), ((a.max(b) + 0.5) / 2).floor_to_i64_try().ok_or(0))

between : F64, F64, I64 -> (F64, F64)
between = |start, end, cell| {
	low = 2 * cell.to_f64() - 0.5
	high = low + 3
	if start == end {
		if low <= start and start <= high {
			(0, 1)
		} else {
			(1, 0)
		}
	} else {
		a = (low - start) / (end - start)
		b = (high - start) / (end - start)
		(a.min(b), a.max(b))
	}
}

touches : Motion, I64, I64 -> Bool
touches = |m, x, y| {
	(a, b) = between(m.start.x, m.end.x, x)
	(c, d) = between(m.start.y, m.end.y, y)
	a.max(c).max(0) <= b.min(d).min(1)
}

sub : Vec, Vec -> Vec
sub = |a, b| { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z }

dot : Vec, Vec -> F64
dot = |a, b| a.x * b.x + a.y * b.y + a.z * b.z

collide : Motion, Motion -> Bool
collide = |left, right| {
	p = sub(right.start, left.start)
	w = sub(sub(right.end, right.start), sub(left.end, left.start))
	a = dot(w, w)
	b = 2 * dot(p, w)
	c = dot(p, p) - 1
	if a == 0 {
		return c <= 0
	}
	d = b * b - 4 * a * c
	if d < 0 {
		return False
	}
	root = d.sqrt()
	(-b - root) / (2 * a) <= 1 and (-b + root) / (2 * a) >= 0
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
