// FFT: transform 262,144 complex numbers by a radix-2 fast Fourier transform, again and again.
import std;
import math;
import os;

let N = 262144;

// `+` and `-` work on structs of floats element by element.
struct Complex { re: f64, im: f64 }

fn mul(a: Complex, b: Complex) -> Complex {
    Complex { a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re }
}

fn fft(x: Complex[:]) {
    var j = 0;
    for i in 1..x.len {
        var bit = x.len >> 1;
        while j & bit != 0 {
            j ^= bit;
            bit >>= 1;
        }
        j ^= bit;
        if i < j {
            let t = x[i];
            x[i] = x[j];
            x[j] = t;
        }
    }
    var len = 2;
    while len <= x.len {
        let angle = -2.0 * PI / len;
        let turn = Complex { cos(angle), sin(angle) };
        var start = 0;
        while start < x.len {
            var w = Complex { 1.0, 0.0 };
            for k in start..start + len / 2 {
                let u = x[k];
                let v = x[k + len / 2].mul(w);
                x[k] = u + v;
                x[k + len / 2] = u - v;
                w = w.mul(turn);
            }
            start += len;
        }
        len <<= 1;
    }
}

fn main() {
    let passes, ok = parse_int(args()[1]);
    guard ok else { abort("usage: fft PASSES"); }
    var x: Complex[>..] = [];
    x.resize(N, Complex { 0.0, 0.0 });
    var sum = Complex { 0.0, 0.0 };
    for pass in passes {
        for i in N {
            x[i] = Complex { (((i * 73 + pass * 31 + 19) & 1023) - 512) / 512.0, (((i * 19 + pass * 97 + 7) & 1023) - 512) / 1024.0 };
        }
        fft(x);
        var i = 0;
        while i < N {
            sum = sum + x[i];
            i += 17;
        }
    }
    var line: u8[>..] = [];
    format_flt(line, sum.re, 6);
    line.push(' ');
    format_flt(line, sum.im, 6);
    print(line);
}
