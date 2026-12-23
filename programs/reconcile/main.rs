// Reconcile: settle invoices in a hash map against payments, and add up what is still owed.
use std::collections::HashMap;

fn mix(i: u64) -> u64 {
    let mut z = i.wrapping_add(0x9e3779b97f4a7c15);
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

fn main() {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut unpaid = HashMap::new();
    for i in 0..n {
        unpaid.insert(mix(i), i % 1000 + 1);
    }

    let (mut settled, mut unknown) = (0u64, 0u64);
    for j in 0..4 * n {
        let r = mix(2 * n + j);
        let number = mix(r % (2 * n));
        let paid = (r >> 32) % 1000 + 1;
        match unpaid.get_mut(&number) {
            None => unknown += 1,
            Some(owed) if *owed > paid => *owed -= paid,
            Some(_) => {
                unpaid.remove(&number);
                settled += 1;
            }
        }
    }

    let (mut owing, mut checksum) = (0u64, 0u64);
    for (number, owed) in &unpaid {
        owing += owed;
        checksum = checksum.wrapping_add(number.wrapping_mul(*owed));
    }
    println!("settled {settled}\nunknown {unknown}");
    println!("unpaid {}\nowing {owing} {checksum}", unpaid.len());
}
