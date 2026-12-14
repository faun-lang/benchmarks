// Towers: solve the towers of Hanoi for 13 disks, each disk a linked node, as many times as asked.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/towers.h (MIT), changed to take its number of iterations as an argument and to build and move the tower on other piles in each run.

struct TowersDisk {
    size: i32,
    next: Option<Box<TowersDisk>>,
}

#[derive(Default)]
struct Towers {
    piles: [Option<Box<TowersDisk>>; 3],
    moves_done: i32,
}

impl Towers {
    // Which piles the tower is built on and moved to turns with each run, so
    // that no two runs are alike.
    fn benchmark(&mut self, run: u64) -> i32 {
        let from_pile = (run % 3) as usize;
        let to_pile = ((run + 1) % 3) as usize;
        self.piles = Default::default();
        self.build_tower_at(from_pile, 13);
        self.moves_done = 0;
        self.move_disks(13, from_pile, to_pile);
        self.moves_done
    }

    fn verify_result(result: i32) -> bool {
        result == 8191
    }

    fn push_disk(&mut self, mut disk: Box<TowersDisk>, pile: usize) {
        let top = self.piles[pile].take();
        if let Some(top) = &top {
            if disk.size >= top.size {
                eprintln!("Cannot put a big disk on a smaller one");
                std::process::exit(1);
            }
        }
        disk.next = top;
        self.piles[pile] = Some(disk);
    }

    fn pop_disk_from(&mut self, pile: usize) -> Box<TowersDisk> {
        let Some(mut top) = self.piles[pile].take() else {
            eprintln!("Attempting to remove a disk from an empty pile");
            std::process::exit(1);
        };
        self.piles[pile] = top.next.take();
        top
    }

    fn move_top_disk(&mut self, from_pile: usize, to_pile: usize) {
        let disk = self.pop_disk_from(from_pile);
        self.push_disk(disk, to_pile);
        self.moves_done += 1;
    }

    fn build_tower_at(&mut self, pile: usize, disks: i32) {
        for i in (0..=disks).rev() {
            self.push_disk(
                Box::new(TowersDisk {
                    size: i,
                    next: None,
                }),
                pile,
            );
        }
    }

    fn move_disks(&mut self, disks: i32, from_pile: usize, to_pile: usize) {
        if disks == 1 {
            self.move_top_disk(from_pile, to_pile);
        } else {
            let other_pile = (3 - from_pile) - to_pile;
            self.move_disks(disks - 1, from_pile, other_pile);
            self.move_top_disk(from_pile, to_pile);
            self.move_disks(disks - 1, other_pile, to_pile);
        }
    }
}

fn main() {
    let iterations: u64 = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: towers ITERATIONS");
            std::process::exit(2);
        }
    };
    let mut towers = Towers::default();
    let mut total: i64 = 0;
    for run in 0..iterations {
        let result = towers.benchmark(run);
        if !Towers::verify_result(result) {
            println!("Benchmark failed with incorrect result");
            std::process::exit(1);
        }
        total += result as i64;
    }
    println!("ok\n{total}");
}
