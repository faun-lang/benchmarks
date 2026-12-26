# Trace rays through a scene of reflective spheres above a checkerboard.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	size = n.to_f64()
	var $sum = vec(0, 0, 0)
	for y in 0..<n {
		for x in 0..<n {
			ray = vec(2 * (x.to_f64() + 0.5) / size - 1, 1 - 2 * (y.to_f64() + 0.5) / size, -1.6)
			c = trace(vec(0, 0.35, 1.2), unit(ray), vec(0, 0, 0), 1, 4)
			$sum = add($sum, vec(clamp(c.x), clamp(c.y), clamp(c.z)))
		}
	}
	pixels = size * size
	Stdout.line!("${fixed($sum.x / pixels)?} ${fixed($sum.y / pixels)?} ${fixed($sum.z / pixels)?}")
}

Vec : { x : F64, y : F64, z : F64 }

Sphere : { center : Vec, radius : F64, color : Vec, reflectance : F64 }

Hit : { distance : F64, normal : Vec, color : Vec, reflectance : F64 }

vec : F64, F64, F64 -> Vec
vec = |x, y, z| { x, y, z }

add : Vec, Vec -> Vec
add = |a, b| vec(a.x + b.x, a.y + b.y, a.z + b.z)

sub : Vec, Vec -> Vec
sub = |a, b| vec(a.x - b.x, a.y - b.y, a.z - b.z)

scale : Vec, F64 -> Vec
scale = |a, k| vec(a.x * k, a.y * k, a.z * k)

dot : Vec, Vec -> F64
dot = |a, b| a.x * b.x + a.y * b.y + a.z * b.z

unit : Vec -> Vec
unit = |a| scale(a, 1 / dot(a, a).sqrt())

clamp : F64 -> F64
clamp = |x| x.max(0).min(1)

meet : Sphere, Vec, Vec -> F64
meet = |sphere, origin, dir| {
	offset = sub(origin, sphere.center)
	b = dot(offset, dir)
	d = b * b - (dot(offset, offset) - sphere.radius * sphere.radius)
	if d <= 0 {
		return 1e30
	}
	near = -b - d.sqrt()
	t = if near < 0.0001 {
		-b + d.sqrt()
	} else {
		near
	}
	if t < 0.0001 {
		1e30
	} else {
		t
	}
}

nearest : Vec, Vec -> Try(Hit, [Miss])
nearest = |origin, dir| {
	var $best = Err(Miss)
	var $distance = 1.F64 * 1e30
	for s in spheres {
		t = meet(s, origin, dir)
		if t < $distance {
			normal = scale(sub(add(origin, scale(dir, t)), s.center), 1 / s.radius)
			$distance = t
			$best = Ok({ distance: t, normal, color: s.color, reflectance: s.reflectance })
		}
	}
	if dir.y < 0 {
		t = (-1 - origin.y) / dir.y
		if t < $distance {
			p = add(origin, scale(dir, t))
			square = p.x.floor_to_i64_try().ok_or(0) + p.z.floor_to_i64_try().ok_or(0)
			color = if square % 2 != 0 {
				vec(0.85, 0.85, 0.85)
			} else {
				vec(0.2, 0.22, 0.26)
			}
			return Ok({ distance: t, normal: vec(0, 1, 0), color, reflectance: 0.2 })
		}
	}
	$best
}

trace : Vec, Vec, Vec, F64, U64 -> Vec
trace = |origin, dir, color, weight, left| {
	if left == 0 {
		return color
	}
	hit = match nearest(origin, dir) {
		Ok(h) => h
		Err(_) => {
			sky = 0.5 * (dir.y + 1)
			return add(color, scale(vec(0.15 + 0.35 * sky, 0.25 + 0.45 * sky, 0.45 + 0.5 * sky), weight))
		}
	}
	normal = hit.normal
	point = add(add(origin, scale(dir, hit.distance)), scale(normal, 0.0001))
	light = sub(vec(4, 6, -1), point)
	distance = dot(light, light).sqrt()
	towards = scale(light, 1 / distance)
	facing = dot(normal, towards)
	lit = facing > 0 and !spheres.any(|s| meet(s, point, towards) < distance)
	diffuse = if lit {
		facing
	} else {
		0
	}
	var $highlight = 0.F64
	if lit {
		$highlight = dot(normal, unit(sub(towards, dir))).max(0)
		for _ in 0..<5 {
			$highlight = $highlight * $highlight
		}
	}
	spec = 0.6 * $highlight
	lighting = add(scale(hit.color, 0.14 + 0.86 * diffuse), vec(spec, spec, spec))
	bounced = unit(sub(dir, scale(normal, 2 * dot(dir, normal))))
	trace(point, bounced, add(color, scale(lighting, weight * (1 - hit.reflectance))), weight * hit.reflectance, left - 1)
}

spheres : List(Sphere)
spheres = [
	{ center: vec(0.0, 0.0, -4.5), radius: 1.0, color: vec(0.90, 0.25, 0.20), reflectance: 0.35 },
	{ center: vec(-2.1, -0.2, -5.2), radius: 0.8, color: vec(0.20, 0.85, 0.30), reflectance: 0.25 },
	{ center: vec(2.0, 0.1, -5.0), radius: 0.9, color: vec(0.20, 0.45, 0.95), reflectance: 0.45 },
	{ center: vec(-0.8, 1.2, -6.2), radius: 0.7, color: vec(0.95, 0.85, 0.20), reflectance: 0.30 },
	{ center: vec(1.1, -0.4, -3.2), radius: 0.45, color: vec(0.85, 0.30, 0.90), reflectance: 0.50 },
	{ center: vec(-1.2, -0.55, -3.4), radius: 0.35, color: vec(0.25, 0.90, 0.90), reflectance: 0.40 },
]

fixed : F64 -> Try(Str, [OutOfRange])
fixed = |value| {
	sign = if value < 0 {
		"-"
	} else {
		""
	}
	scaled = (value.abs() * 1000000).round_to_u64_try()?
	digits = (scaled % 1000000).to_str()
	padding = "0".repeat(6 - digits.count_utf8_bytes())
	Ok("${sign}${(scaled // 1000000).to_str()}.${padding}${digits}")
}
