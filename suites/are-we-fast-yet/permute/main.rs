// Permute: walk every permutation of seven numbers by swapping in place, as many times as asked.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/permute.h (MIT), changed to take its number of iterations as an argument.

#[derive(Default)]
struct Permute {
    count: i32,
    checksum: i32,
    v: Vec<i32>,
}

impl Permute {
    fn benchmark(&mut self) -> i32 {
        self.count = 0;
        self.checksum = 0;
        self.v = vec![0, 1, 2, 3, 4, 5, 6];
        self.permute(7);
        self.checksum
    }

    fn verify_result(&self, result: i32) -> bool {
        result == 720 && self.count == 8660
    }

    fn permute(&mut self, n: usize) {
        self.count += 1;
        if n != 1 {
            self.permute(n - 1);
            for i in (0..n - 1).rev() {
                self.v.swap(n - 1, i);
                self.permute(n - 1);
                self.v.swap(n - 1, i);
            }
        } else {
            self.checksum = ((self.checksum * 31) + self.v[0]) & 65535;
        }
    }
}

fn main() {
    let iterations: u64 = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: permute ITERATIONS");
            std::process::exit(2);
        }
    };
    let mut permute = Permute::default();
    let mut total: i64 = 0;
    for _ in 0..iterations {
        let result = permute.benchmark();
        if !permute.verify_result(result) {
            println!("Benchmark failed with incorrect result");
            std::process::exit(1);
        }
        total += result as i64;
    }
    println!("ok\n{total}");
}
