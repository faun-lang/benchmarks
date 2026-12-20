// Conjugate gradient: solve a sparse symmetric system stored in compressed rows.

const ROUNDS: usize = 20;

struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }

    fn fraction(&mut self) -> f64 {
        (self.next() >> 11) as f64 * 2f64.powi(-53)
    }
}

/// Row `i`'s entries are `columns[starts[i]..starts[i + 1]]`, its diagonal first.
struct Matrix {
    starts: Vec<usize>,
    columns: Vec<usize>,
    values: Vec<f64>,
}

impl Matrix {
    fn random(n: usize, random: &mut SplitMix64) -> Matrix {
        let mut edges = Vec::new();
        for _ in 0..4 * n {
            let i = (random.next() % n as u64) as usize;
            let j = (random.next() % n as u64) as usize;
            let w = random.fraction();
            if i != j {
                edges.push((i, j, w));
            }
        }

        let mut starts = vec![0; n + 1];
        for i in 0..n {
            starts[i + 1] = 1;
        }
        for &(i, j, _) in &edges {
            starts[i + 1] += 1;
            starts[j + 1] += 1;
        }
        for i in 0..n {
            starts[i + 1] += starts[i];
        }
        let mut columns = vec![0; starts[n]];
        let mut values = vec![0.0; starts[n]];
        let mut filled: Vec<usize> = starts[..n].iter().map(|start| start + 1).collect();
        for &(i, j, w) in &edges {
            columns[filled[i]] = j;
            values[filled[i]] = -w;
            filled[i] += 1;
            columns[filled[j]] = i;
            values[filled[j]] = -w;
            filled[j] += 1;
        }
        for i in 0..n {
            let mut sum = 0.0;
            for value in &values[starts[i] + 1..starts[i + 1]] {
                sum -= value;
            }
            columns[starts[i]] = i;
            values[starts[i]] = 1.0 + sum;
        }
        Matrix {
            starts,
            columns,
            values,
        }
    }

    fn multiply(&self, p: &[f64], q: &mut [f64]) {
        for (i, q) in q.iter_mut().enumerate() {
            let mut sum = 0.0;
            for k in self.starts[i]..self.starts[i + 1] {
                sum += self.values[k] * p[self.columns[k]];
            }
            *q = sum;
        }
    }
}

fn dot(u: &[f64], v: &[f64]) -> f64 {
    let mut sum = 0.0;
    for (a, b) in u.iter().zip(v) {
        sum += a * b;
    }
    sum
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = SplitMix64(0);
    let a = Matrix::random(n, &mut random);
    let mut x = vec![0.0; n];
    let mut r: Vec<f64> = (0..n).map(|_| random.fraction()).collect();
    let mut p = r.clone();
    let mut q = vec![0.0; n];

    let mut rr = dot(&r, &r);
    for _ in 0..ROUNDS {
        a.multiply(&p, &mut q);
        let alpha = rr / dot(&p, &q);
        for i in 0..n {
            x[i] += alpha * p[i];
            r[i] -= alpha * q[i];
        }
        let next = dot(&r, &r);
        let beta = next / rr;
        for i in 0..n {
            p[i] = r[i] + beta * p[i];
        }
        rr = next;
    }

    let mut sum = 0.0;
    for value in &x {
        sum += value;
    }
    println!("residual {:.9}", rr.sqrt());
    println!("sum {sum:.9}");
}
