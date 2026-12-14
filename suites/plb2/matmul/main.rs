// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop, and print the middle element of the product.
// plb2's src/rust/matmul.rs (CC0), changed to take its size as its argument and to print six decimals, as the C does.
fn matgen(n: usize) -> Vec<Vec<f64>> {
    let mut a = vec![vec![0f64; n]; n];
    let tmp = 1.0 / (n as f64) / (n as f64);
    for i in 0..n {
        for j in 0..n {
            let ii = i as i64;
            let jj = j as i64;
            a[i][j] = tmp * ((ii - jj) as f64) * ((ii + jj) as f64);
        }
    }
    return a;
}

fn matmul(n: usize, a: Vec<Vec<f64>>, b: Vec<Vec<f64>>) -> Vec<Vec<f64>> {
    let mut c = vec![vec![0f64; n]; n];
    for (ai, ci) in a.iter().zip(&mut c) {
        for (&aik, bk) in ai.iter().zip(&b) {
            for (cij, &bkj) in ci.iter_mut().zip(bk) {
                *cij += aik * bkj;
            }
        }
    }
    return c;
}

fn main() {
    let Some(n) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<usize>().ok())
    else {
        eprintln!("usage: matmul N");
        std::process::exit(2);
    };
    let a = matgen(n);
    let b = matgen(n);
    let c = matmul(n, a, b);
    println!("{:.6}", c[n >> 1][n >> 1]);
}
