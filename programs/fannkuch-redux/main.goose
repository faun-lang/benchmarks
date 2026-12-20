// Fannkuch-redux: count the flips of every permutation's front until 0 comes first.
import std;
import os;

fn flips(perm: i64[:], order: i64[:]) -> i64 {
    perm.copy_from(order);
    var count = 0;
    while perm[0] != 0 {
        reverse(perm[..perm[0] + 1]);
        count++;
    }
    return count;
}

// Turn the first i + 1 elements left by one, for the shortest prefix that
// has not yet been turned i + 1 times. Returns false after the last permutation.
fn next_permutation(order: i64[:], turns: i64[:]) -> bool {
    for i in 1 .. order.len {
        let first = order[0];
        for j in i { order[j] = order[j + 1]; }
        order[i] = first;
        turns[i]++;
        if turns[i] <= i { return true; }
        turns[i] = 0;
    }
    return false;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: fannkuch-redux N"); }
    var order: i64[>..] = [];
    var turns: i64[>..] = [];
    var perm: i64[>..] = [];
    for i in n { order.push(i); turns.push(0); perm.push(0); }
    var checksum = 0;
    var max_flips = 0;
    var index = 0;
    loop {
        let count = flips(perm, order);
        checksum += if index % 2 == 0 { count } else { -count };
        max_flips = max(max_flips, count);
        if !next_permutation(order, turns) { break; }
        index++;
    }
    print(checksum);
    print("Pfannkuchen(", n, ") = ", max_flips);
}
