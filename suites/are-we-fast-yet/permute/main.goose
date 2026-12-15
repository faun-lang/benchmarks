// Permute: walk every permutation of seven numbers by swapping in place, as many times as asked.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/permute.h (MIT), changed to take its number of iterations as an argument.
import std;
import os;

struct Permute { count: i64, checksum: i64, v: i64[7] }

recursive fn permute(p: Permute&, n: i64) {
    p.count++;
    if n != 1 {
        permute(p, n - 1);
        var i = n - 2;
        while i >= 0 {
            swap(p.v[n - 1], p.v[i]);
            permute(p, n - 1);
            swap(p.v[n - 1], p.v[i]);
            i--;
        }
    } else {
        p.checksum = ((p.checksum * 31) + p.v[0]) & 65535;
    }
}

fn benchmark(p: Permute&) -> i64 {
    p.count = 0;
    p.checksum = 0;
    p.v = [0, 1, 2, 3, 4, 5, 6];
    permute(p, 7);
    return p.checksum;
}

fn verify_result(p: Permute&, result: i64) -> bool { result == 720 && p.count == 8660 }

fn main() {
    let iterations, ok = parse_int(args()[1]);
    guard ok else { abort("usage: permute ITERATIONS"); }
    var p = Permute { .. };
    var total = 0;
    for run in iterations {
        let result = benchmark(p);
        guard verify_result(p, result) else { print("Benchmark failed with incorrect result"); exit(1); }
        total += result;
    }
    print("ok\n", total);
}
