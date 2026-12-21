// Echo: mix a byte signal with a delayed copy of itself 64 times.
fn echo(input: &[u8], output: &mut [u8]) {
    for (i, sample) in output.iter_mut().enumerate() {
        *sample = if i < 4096 {
            input[i]
        } else {
            ((input[i] as u16 + input[i - 4096] as u16) / 2) as u8
        };
    }
}

fn main() {
    let n = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or(1048576);
    let mut state = 12345_u64;
    let mut a: Vec<u8> = (0..n)
        .map(|_| {
            state ^= state << 13;
            state ^= state >> 7;
            state ^= state << 17;
            state as u8
        })
        .collect();
    let mut b = vec![0; n];
    for _ in 0..32 {
        echo(&a, &mut b);
        echo(&b, &mut a);
    }
    let total: u64 = a.iter().map(|&s| u64::from(s)).sum();
    println!("{total}");
}
