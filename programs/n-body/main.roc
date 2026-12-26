# Advance the Sun and four planets in steps of one hundredth of a year.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	momentum = planets.fold(zero, |sum, p| add(sum, scale(p.velocity, p.mass)))
	velocity = { x: -momentum.x / solar_mass, y: -momentum.y / solar_mass, z: -momentum.z / solar_mass }
	sun = { position: zero, velocity, mass: solar_mass }
	var $bodies = [sun].concat(planets)
	Stdout.line!(fixed(energy($bodies)?)?)?
	for _ in 0..<n {
		$bodies = advance($bodies)?
	}
	Stdout.line!(fixed(energy($bodies)?)?)
}

Vector : { x : F64, y : F64, z : F64 }

Body : { position : Vector, velocity : Vector, mass : F64 }

zero : Vector
zero = { x: 0, y: 0, z: 0 }

add : Vector, Vector -> Vector
add = |a, b| { x: a.x + b.x, y: a.y + b.y, z: a.z + b.z }

sub : Vector, Vector -> Vector
sub = |a, b| { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z }

scale : Vector, F64 -> Vector
scale = |v, k| { x: v.x * k, y: v.y * k, z: v.z * k }

squared : Vector -> F64
squared = |v| v.x * v.x + v.y * v.y + v.z * v.z

solar_mass = 4 * F64.pi * F64.pi

planet : Vector, Vector, F64 -> Body
planet = |position, daily, mass| { position, velocity: scale(daily, 365.24), mass: mass * solar_mass }

planets = [
	# Jupiter
	planet({ x: 4.84143144246472090e+00, y: -1.16032004402742839e+00, z: -1.03622044471123109e-01 }, { x: 1.66007664274403694e-03, y: 7.69901118419740425e-03, z: -6.90460016972063023e-05 }, 9.54791938424326609e-04),
	# Saturn
	planet({ x: 8.34336671824457987e+00, y: 4.12479856412430479e+00, z: -4.03523417114321381e-01 }, { x: -2.76742510726862411e-03, y: 4.99852801234917238e-03, z: 2.30417297573763929e-05 }, 2.85885980666130812e-04),
	# Uranus
	planet({ x: 1.28943695621391310e+01, y: -1.51111514016986312e+01, z: -2.23307578892655734e-01 }, { x: 2.96460137564761618e-03, y: 2.37847173959480950e-03, z: -2.96589568540237556e-05 }, 4.36624404335156298e-05),
	# Neptune
	planet({ x: 1.53796971148509165e+01, y: -2.59193146099879641e+01, z: 1.79258772950371181e-01 }, { x: 2.68067772490389322e-03, y: 1.62824170038242295e-03, z: -9.51592254519715870e-05 }, 5.15138902046611451e-05),
]

advance : List(Body) -> Try(List(Body), [OutOfBounds])
advance = |bodies| {
	var $system = bodies
	for i in 0..<bodies.len() {
		for j in (i + 1)..<bodies.len() {
			a = $system.get(i)?
			b = $system.get(j)?
			d = sub(a.position, b.position)
			r = squared(d).sqrt()
			magnitude = 0.01 / (r * r * r)
			va = sub(a.velocity, scale(scale(d, b.mass), magnitude))
			vb = add(b.velocity, scale(scale(d, a.mass), magnitude))
			$system = $system.set(i, { ..a, velocity: va })?
			$system = $system.set(j, { ..b, velocity: vb })?
		}
	}
	Ok($system.map(|{ position, velocity, mass }|
		{ position: add(position, scale(velocity, 0.01)), velocity, mass }))
}

energy : List(Body) -> Try(F64, [OutOfBounds])
energy = |bodies| {
	var $total = 0.F64
	for (i, a) in bodies.iter().with_index() {
		$total = $total + 0.5 * a.mass * squared(a.velocity)
		for j in (i + 1)..<bodies.len() {
			b = bodies.get(j)?
			distance = squared(sub(a.position, b.position)).sqrt()
			$total = $total - a.mass * b.mass / distance
		}
	}
	Ok($total)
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
