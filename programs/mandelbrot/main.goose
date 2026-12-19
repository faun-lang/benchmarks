// Mandelbrot: draw the Mandelbrot set as a PBM bitmap, eight pixels to a byte.
import std;
import os;

fn in_set(cr: f64, ci: f64) -> bool {
    var zr = 0.0;
    var zi = 0.0;
    var tr = 0.0;
    var ti = 0.0;
    var i = 0;
    while i < 50 && tr + ti <= 4.0 {
        zi = 2.0 * zr * zi + ci;
        zr = tr - ti + cr;
        tr = zr * zr;
        ti = zi * zi;
        i++;
    }
    return tr + ti <= 4.0;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: mandelbrot SIZE"); }
    var out: u8[>..] = [];
    format(out, "P4\n", n, " ", n, "\n");
    for y in n {
        let ci = 2.0 * y / n - 1.0;
        var x = 0;
        while x < n {
            var byte: u8 = 0;
            for bit in x .. x + 8 {
                byte <<= 1;
                if bit < n && in_set(2.0 * bit / n - 1.5, ci) { byte |= 1; }
            }
            out.push(byte);
            x += 8;
        }
        // Output goes out in blocks, as a buffered writer's would.
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
