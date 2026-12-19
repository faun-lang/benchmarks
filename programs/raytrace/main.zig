// Raytrace: trace a ray through each pixel of a picture of six shiny spheres over a checkered floor.
const std = @import("std");
const inf = std.math.inf(f64);

const Vec = struct {
    x: f64,
    y: f64,
    z: f64,

    fn add(a: Vec, b: Vec) Vec {
        return .{ .x = a.x + b.x, .y = a.y + b.y, .z = a.z + b.z };
    }

    fn sub(a: Vec, b: Vec) Vec {
        return .{ .x = a.x - b.x, .y = a.y - b.y, .z = a.z - b.z };
    }

    fn scale(a: Vec, k: f64) Vec {
        return .{ .x = a.x * k, .y = a.y * k, .z = a.z * k };
    }

    fn dot(a: Vec, b: Vec) f64 {
        return a.x * b.x + a.y * b.y + a.z * b.z;
    }

    fn unit(a: Vec) Vec {
        return a.scale(1 / @sqrt(a.dot(a)));
    }
};

fn vec(x: f64, y: f64, z: f64) Vec {
    return .{ .x = x, .y = y, .z = z };
}

const Sphere = struct {
    center: Vec,
    radius: f64,
    color: Vec,
    reflectance: f64,

    // How far along the ray from `from` in direction `dir` it meets the sphere, or infinity.
    fn meet(s: Sphere, from: Vec, dir: Vec) f64 {
        const offset = from.sub(s.center);
        const b = offset.dot(dir);
        const d = b * b - (offset.dot(offset) - s.radius * s.radius);
        if (d <= 0) return inf;
        var t = -b - @sqrt(d);
        if (t < 1e-4) t = -b + @sqrt(d);
        return if (t < 1e-4) inf else t;
    }
};

const spheres = [_]Sphere{
    .{ .center = vec(0.0, 0.0, -4.5), .radius = 1.0, .color = vec(0.90, 0.25, 0.20), .reflectance = 0.35 },
    .{ .center = vec(-2.1, -0.2, -5.2), .radius = 0.8, .color = vec(0.20, 0.85, 0.30), .reflectance = 0.25 },
    .{ .center = vec(2.0, 0.1, -5.0), .radius = 0.9, .color = vec(0.20, 0.45, 0.95), .reflectance = 0.45 },
    .{ .center = vec(-0.8, 1.2, -6.2), .radius = 0.7, .color = vec(0.95, 0.85, 0.20), .reflectance = 0.30 },
    .{ .center = vec(1.1, -0.4, -3.2), .radius = 0.45, .color = vec(0.85, 0.30, 0.90), .reflectance = 0.50 },
    .{ .center = vec(-1.2, -0.55, -3.4), .radius = 0.35, .color = vec(0.25, 0.90, 0.90), .reflectance = 0.40 },
};

const light = vec(4.0, 6.0, -1.0);

const Hit = struct {
    distance: f64 = inf,
    normal: Vec = undefined,
    color: Vec = undefined,
    reflectance: f64 = undefined,
};

fn nearest(from: Vec, dir: Vec) Hit {
    var hit: Hit = .{};
    for (spheres) |s| {
        const t = s.meet(from, dir);
        if (t < hit.distance) {
            const normal = from.add(dir.scale(t)).sub(s.center).scale(1 / s.radius);
            hit = .{ .distance = t, .normal = normal, .color = s.color, .reflectance = s.reflectance };
        }
    }
    const t = (-1 - from.y) / dir.y;
    if (dir.y < 0 and t < hit.distance) {
        const p = from.add(dir.scale(t));
        const square: i64 = @intFromFloat(@floor(p.x) + @floor(p.z));
        const color = if (@rem(square, 2) != 0) vec(0.85, 0.85, 0.85) else vec(0.20, 0.22, 0.26);
        hit = .{ .distance = t, .normal = vec(0, 1, 0), .color = color, .reflectance = 0.2 };
    }
    return hit;
}

fn shadowed(from: Vec, dir: Vec, distance: f64) bool {
    for (spheres) |s| {
        if (s.meet(from, dir) < distance) return true;
    }
    return false;
}

fn trace(start: Vec, direction: Vec) Vec {
    var from = start;
    var dir = direction;
    var color = vec(0, 0, 0);
    var weight: f64 = 1;
    for (0..4) |_| {
        const hit = nearest(from, dir);
        if (hit.distance == inf) {
            const sky = 0.5 * (dir.y + 1);
            const blue = vec(0.15 + 0.35 * sky, 0.25 + 0.45 * sky, 0.45 + 0.50 * sky);
            return color.add(blue.scale(weight));
        }
        const n = hit.normal;
        from = from.add(dir.scale(hit.distance)).add(n.scale(1e-4));
        const to_light = light.sub(from);
        const distance = @sqrt(to_light.dot(to_light));
        const towards = to_light.scale(1 / distance);
        var diffuse: f64 = 0;
        var highlight: f64 = 0;
        if (n.dot(towards) > 0 and !shadowed(from, towards, distance)) {
            diffuse = n.dot(towards);
            var h = n.dot(towards.sub(dir).unit());
            if (h > 0) {
                for (0..5) |_| h *= h;
                highlight = 0.6 * h;
            }
        }
        const lit = hit.color.scale(0.14 + 0.86 * diffuse).add(vec(highlight, highlight, highlight));
        color = color.add(lit.scale(weight * (1 - hit.reflectance)));
        weight *= hit.reflectance;
        dir = dir.sub(n.scale(2 * dir.dot(n))).unit();
    }
    return color;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "512", 10);
    const size: f64 = @floatFromInt(n);
    const camera = vec(0.0, 0.35, 1.2);
    var sum = vec(0, 0, 0);
    for (0..n) |y| {
        for (0..n) |x| {
            const fx: f64 = @floatFromInt(x);
            const fy: f64 = @floatFromInt(y);
            const pixel = vec(2 * (fx + 0.5) / size - 1, 1 - 2 * (fy + 0.5) / size, -1.6);
            const c = trace(camera, pixel.unit());
            sum = sum.add(vec(std.math.clamp(c.x, 0, 1), std.math.clamp(c.y, 0, 1), std.math.clamp(c.z, 0, 1)));
        }
    }

    const pixels = size * size;
    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d:.6} {d:.6} {d:.6}\n", .{ sum.x / pixels, sum.y / pixels, sum.z / pixels });
    try stdout.interface.flush();
}
