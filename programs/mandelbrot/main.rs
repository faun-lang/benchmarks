// Mandelbrot: draw the Mandelbrot set as a PBM bitmap, eight pixels to a byte.
use std::io::{self, BufWriter, Write};

fn in_set(cr: f64, ci: f64) -> bool {
    let (mut zr, mut zi, mut tr, mut ti) = (0.0, 0.0, 0.0, 0.0);
    let mut i = 0;
    while i < 50 && tr + ti <= 4.0 {
        zi = 2.0 * zr * zi + ci;
        zr = tr - ti + cr;
        tr = zr * zr;
        ti = zi * zi;
        i += 1;
    }
    tr + ti <= 4.0
}

fn main() -> io::Result<()> {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(200);
    let mut out = BufWriter::new(io::stdout().lock());
    write!(out, "P4\n{n} {n}\n")?;
    for y in 0..n {
        let ci = 2.0 * y as f64 / n as f64 - 1.0;
        for x in (0..n).step_by(8) {
            let mut byte = 0u8;
            for bit in x..x + 8 {
                byte = byte << 1 | (bit < n && in_set(2.0 * bit as f64 / n as f64 - 1.5, ci)) as u8;
            }
            out.write_all(&[byte])?;
        }
    }
    out.flush()
}
