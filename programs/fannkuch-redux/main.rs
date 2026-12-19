// Fannkuch-redux: count the flips of every permutation's front until 0 comes first.

fn flips(perm: &mut [usize], order: &[usize]) -> i64 {
    perm.copy_from_slice(order);
    let mut flips = 0;
    while perm[0] != 0 {
        let first = perm[0];
        perm[..=first].reverse();
        flips += 1;
    }
    flips
}

// Turn the first i + 1 elements left by one, for the shortest prefix that
// has not yet been turned i + 1 times. Returns false after the last permutation.
fn next_permutation(order: &mut [usize], turns: &mut [usize]) -> bool {
    for i in 1..order.len() {
        order[..=i].rotate_left(1);
        turns[i] += 1;
        if turns[i] <= i {
            return true;
        }
        turns[i] = 0;
    }
    false
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(7);
    let mut order: Vec<usize> = (0..n).collect();
    let mut turns = vec![0; n];
    let mut perm = vec![0; n];
    let (mut checksum, mut max_flips) = (0, 0);
    for index in 0.. {
        let count = flips(&mut perm, &order);
        checksum += if index % 2 == 0 { count } else { -count };
        max_flips = max_flips.max(count);
        if !next_permutation(&mut order, &mut turns) {
            break;
        }
    }
    println!("{checksum}\nPfannkuchen({n}) = {max_flips}");
}
