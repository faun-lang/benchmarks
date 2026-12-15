// Mandelbrot, after the benchmarks game's C program by Greg Buchholz: the
// set as a PBM bitmap, eight pixels to a byte.
import std;
import os;

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: mandelbrot SIZE"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: mandelbrot SIZE"); }
    let w = n;
    let h = n;
    let iter = 50;
    let limit = 2.0;
    var out: u8[>..] = [];
    format(out, "P4\n", w, " ", h, "\n");
    var bit_num = 0;
    var byte_acc: u8 = 0;
    for y in h {
        for x in w {
            var zr = 0.0;
            var zi = 0.0;
            var tr = 0.0;
            var ti = 0.0;
            let cr = 2.0 * x / w - 1.5;
            let ci = 2.0 * y / h - 1.0;
            var i = 0;
            while i < iter && tr + ti <= limit * limit {
                zi = 2.0 * zr * zi + ci;
                zr = tr - ti + cr;
                tr = zr * zr;
                ti = zi * zi;
                i++;
            }
            byte_acc <<= 1;
            if tr + ti <= limit * limit { byte_acc |= 1; }
            bit_num++;
            if bit_num == 8 {
                out.push(byte_acc);
                byte_acc = 0;
                bit_num = 0;
            } else if x == w - 1 {
                byte_acc <<= 8 - w % 8;
                out.push(byte_acc);
                byte_acc = 0;
                bit_num = 0;
            }
        }
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
