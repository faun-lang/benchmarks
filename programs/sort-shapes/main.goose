// Sort shapes: sort random, repetitive, ascending and descending numbers with the library's sort.
import std;
import os;

enum Shape { Random, Duplicates, Ascending, Descending }

fn fill(numbers: u64[>..]&, n: i64, shape: Shape) {
    var seed: u64 = 42;
    for i in n {
        seed = seed * 48271 % 2147483647;
        match shape {
            Random => { numbers.push(seed); },
            Duplicates => { numbers.push(seed % 7); },
            Ascending => { numbers.push(i as u64); },
            Descending => { numbers.push((n - i) as u64); },
        }
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: sort-shapes N"); }
    for shape in [Shape.Random, Shape.Duplicates, Shape.Ascending, Shape.Descending] {
        var numbers: u64[>..] = [];
        fill(numbers, n, shape);
        sort(numbers);
        var checksum: u64 = 0;
        for i in n { checksum += numbers[i] * (i + 1) as u64; }
        print(checksum);
    }
}
