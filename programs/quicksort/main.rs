// Quicksort: sort random numbers in place by recursive quicksort.

// Hoare's partition around the middle number, then each part sorted.
fn quicksort(numbers: &mut [u64]) {
    if numbers.len() < 2 {
        return;
    }
    let pivot = numbers[(numbers.len() - 1) / 2];
    let (mut i, mut j) = (0, numbers.len() - 1);
    loop {
        while numbers[i] < pivot {
            i += 1;
        }
        while numbers[j] > pivot {
            j -= 1;
        }
        if i >= j {
            break;
        }
        numbers.swap(i, j);
        i += 1;
        j -= 1;
    }
    quicksort(&mut numbers[..=j]);
    quicksort(&mut numbers[j + 1..]);
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut x = 0u64;
    let mut numbers: Vec<u64> = (0..n)
        .map(|_| {
            x = x
                .wrapping_mul(6364136223846793005)
                .wrapping_add(1442695040888963407);
            x
        })
        .collect();

    quicksort(&mut numbers);
    if !numbers.is_sorted() {
        println!("not sorted");
        std::process::exit(1);
    }
    println!("{} {} {}", numbers[0], numbers[n / 2], numbers[n - 1]);
}
