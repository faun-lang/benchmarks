// Varint: write signed numbers as ZigZag varints and read them back.

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut bytes = Vec::new();
    let mut state = 1i64;
    for _ in 0..n {
        state = state * 48271 % 2147483647;
        let width = 1 << (1 + state % 31);
        let x = state % width - width / 2;
        let mut value = if x >= 0 { 2 * x } else { -2 * x - 1 };
        while value >= 128 {
            bytes.push(((value & 127) | 128) as u8);
            value >>= 7;
        }
        bytes.push(value as u8);
    }

    let (mut total, mut byte_sum, mut value, mut shift) = (0i64, 0i64, 0i64, 0);
    for &byte in &bytes {
        byte_sum += i64::from(byte);
        value |= i64::from(byte & 127) << shift;
        if byte < 128 {
            total += if value & 1 == 0 {
                value / 2
            } else {
                -(value / 2) - 1
            };
            shift = 0;
            value = 0;
        } else {
            shift += 7;
        }
    }
    println!("{} {byte_sum} {total}", bytes.len());
}
