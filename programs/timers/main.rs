// Timers: fire the earliest of many timers and set it again, over and over, putting off others as it goes.
use std::collections::BTreeSet;

const TASKS: u64 = 50000;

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
    let mut due: Vec<u64> = (0..TASKS).map(|task| mix(task) % 1_000_000).collect();
    // Each a time and a task, in order of time and then of task.
    let mut timers = BTreeSet::new();
    for (task, &time) in due.iter().enumerate() {
        timers.insert((time, task));
    }

    let (mut now, mut checksum) = (0, 0u64);
    for j in 0..n {
        let Some((time, task)) = timers.pop_first() else {
            break;
        };
        now = time;
        checksum = checksum.wrapping_mul(31).wrapping_add(task as u64);
        due[task] = now + mix(TASKS + 2 * j) % 1_000_000 + 1;
        timers.insert((due[task], task));

        let s = mix(TASKS + 1 + 2 * j);
        let other = ((s >> 32) % TASKS) as usize;
        timers.remove(&(due[other], other));
        due[other] = now + s % 1_000_000 + 1;
        timers.insert((due[other], other));
    }
    println!("{now} {checksum}");
}
