// Fannkuch-redux, after the benchmarks game's C program by Joseph Piché,
// from the Java by Oleg Mazurov and Isaac Gouy.
import std;
import os;

// The checksum and the most flips of any permutation.
fn fannkuch(n: i64) -> i64, i64 {
    var perm: i64[>..] = [];
    var perm1: i64[>..] = [];
    var count: i64[>..] = [];
    for i in n { perm.push(0); perm1.push(i); count.push(0); }
    var max_flips = 0;
    var perm_count = 0;
    var checksum = 0;
    var r = n;
    loop {
        while r != 1 { count[r - 1] = r; r--; }
        perm.copy_from(perm1);
        var flips = 0;
        loop {
            let k = perm[0];
            if k == 0 { break; }
            reverse(perm[..k + 1]);
            flips++;
        }
        max_flips = max(max_flips, flips);
        checksum += if perm_count % 2 == 0 { flips } else { -flips };
        // The next permutation, by an incremental change to this one.
        loop {
            if r == n { return checksum, max_flips; }
            let perm0 = perm1[0];
            for i in r { perm1[i] = perm1[i + 1]; }
            perm1[r] = perm0;
            count[r] -= 1;
            if count[r] > 0 { break; }
            r++;
        }
        perm_count++;
    }
}

fn main() {
    let given = args();
    var n = 7;
    if given.len > 1 { let parsed, ok = parse_int(given[1]); if ok { n = parsed; } }
    let checksum, max_flips = fannkuch(n);
    print(checksum);
    print("Pfannkuchen(", n, ") = ", max_flips);
}
