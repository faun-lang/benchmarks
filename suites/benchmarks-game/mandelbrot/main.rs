// Mandelbrot: the set on an N by N grid as a PBM bitmap, a pixel set where its
// point stays within two of zero for fifty steps.
use std::io::Write;

/// Whether the point `(cr, ci)` stays within two of zero for fifty steps.
fn inside(cr: f64, ci: f64) -> bool {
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

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: mandelbrot N");
    let mut out = std::io::BufWriter::new(std::io::stdout().lock());
    write!(out, "P4\n{n} {n}\n").unwrap();
    for y in 0..n {
        let ci = 2.0 * y as f64 / n as f64 - 1.0;
        // Eight pixels to a byte, the first the most significant.
        let row: Vec<u8> = (0..n.div_ceil(8))
            .map(|byte| {
                (0..8).fold(0u8, |bits, bit| {
                    let x = byte * 8 + bit;
                    let set = x < n && inside(2.0 * x as f64 / n as f64 - 1.5, ci);
                    bits << 1 | set as u8
                })
            })
            .collect();
        out.write_all(&row).unwrap();
    }
}
