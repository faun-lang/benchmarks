// FFT: transform 262,144 complex numbers by a radix-2 fast Fourier transform, again and again.
use std::f64::consts::PI;
use std::ops::{Add, Mul, Sub};

const N: usize = 262144;

#[derive(Clone, Copy)]
struct Complex {
    re: f64,
    im: f64,
}

impl Add for Complex {
    type Output = Complex;
    fn add(self, b: Complex) -> Complex {
        Complex {
            re: self.re + b.re,
            im: self.im + b.im,
        }
    }
}

impl Sub for Complex {
    type Output = Complex;
    fn sub(self, b: Complex) -> Complex {
        Complex {
            re: self.re - b.re,
            im: self.im - b.im,
        }
    }
}

impl Mul for Complex {
    type Output = Complex;
    fn mul(self, b: Complex) -> Complex {
        Complex {
            re: self.re * b.re - self.im * b.im,
            im: self.re * b.im + self.im * b.re,
        }
    }
}

fn fft(x: &mut [Complex]) {
    let n = x.len();
    let mut j = 0;
    for i in 1..n {
        let mut bit = n >> 1;
        while j & bit != 0 {
            j ^= bit;
            bit >>= 1;
        }
        j ^= bit;
        if i < j {
            x.swap(i, j);
        }
    }
    let mut len = 2;
    while len <= n {
        let angle = -2.0 * PI / len as f64;
        let turn = Complex {
            re: angle.cos(),
            im: angle.sin(),
        };
        for block in x.chunks_mut(len) {
            let (low, high) = block.split_at_mut(len / 2);
            let mut w = Complex { re: 1.0, im: 0.0 };
            for (u, v) in low.iter_mut().zip(high) {
                let t = *v * w;
                *v = *u - t;
                *u = *u + t;
                w = w * turn;
            }
        }
        len <<= 1;
    }
}

fn main() {
    let passes: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(12);
    let mut x = vec![Complex { re: 0.0, im: 0.0 }; N];
    let mut sum = Complex { re: 0.0, im: 0.0 };
    for pass in 0..passes {
        for (i, c) in x.iter_mut().enumerate() {
            c.re = (((i * 73 + pass * 31 + 19) & 1023) as f64 - 512.0) / 512.0;
            c.im = (((i * 19 + pass * 97 + 7) & 1023) as f64 - 512.0) / 1024.0;
        }
        fft(&mut x);
        for c in x.iter().step_by(17) {
            sum = sum + *c;
        }
    }
    println!("{:.6} {:.6}", sum.re, sum.im);
}
