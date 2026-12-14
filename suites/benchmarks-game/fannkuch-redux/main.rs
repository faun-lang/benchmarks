// Fannkuch-redux: for every permutation, count the flips that bring 0 first.

fn flips(permutation: &[usize], scratch: &mut [usize]) -> i32 {
    scratch.copy_from_slice(permutation);
    let mut flips = 0;
    while scratch[0] != 0 {
        let first = scratch[0];
        scratch[..=first].reverse();
        flips += 1;
    }
    flips
}

fn fannkuch(n: usize) -> (i32, i32) {
    let mut permutation: Vec<usize> = (0..n).collect();
    let mut scratch = vec![0; n];
    // How many turns each prefix has left.
    let mut count: Vec<usize> = (1..=n).collect();
    let (mut checksum, mut most) = (0, 0);
    let mut even = true;
    loop {
        let flipped = flips(&permutation, &mut scratch);
        most = most.max(flipped);
        checksum += if even { flipped } else { -flipped };
        even = !even;

        let mut r = 1;
        loop {
            if r == n {
                return (checksum, most);
            }
            permutation[..=r].rotate_left(1);
            count[r] -= 1;
            if count[r] > 0 {
                break;
            }
            count[r] = r + 1;
            r += 1;
        }
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: fannkuch-redux N");
    let (checksum, most) = fannkuch(n);
    println!("{checksum}\nPfannkuchen({n}) = {most}");
}
