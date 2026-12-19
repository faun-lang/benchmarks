// Towers: solve the towers of Hanoi again and again, each pile a linked stack of disks.

struct Disk {
    size: u64,
    below: Option<Box<Disk>>,
}

#[derive(Default)]
struct Towers {
    piles: [Option<Box<Disk>>; 3],
    moves: u64,
}

impl Towers {
    fn put(&mut self, pile: usize, mut disk: Box<Disk>) {
        if let Some(top) = &self.piles[pile] {
            assert!(disk.size < top.size, "a larger disk on a smaller one");
        }
        disk.below = self.piles[pile].take();
        self.piles[pile] = Some(disk);
    }

    fn take(&mut self, pile: usize) -> Option<Box<Disk>> {
        let mut disk = self.piles[pile].take()?;
        self.piles[pile] = disk.below.take();
        Some(disk)
    }

    fn move_disks(&mut self, disks: u32, from: usize, to: usize) {
        if disks == 0 {
            return;
        }
        let via = 3 - from - to;
        self.move_disks(disks - 1, from, via);
        let disk = self.take(from).unwrap();
        self.put(to, disk);
        self.moves += 1;
        self.move_disks(disks - 1, via, to);
    }
}

fn main() {
    let runs: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let mut towers = Towers::default();
    let mut sizes = 0;
    for run in 0..runs {
        for size in (run..run + 13).rev() {
            towers.put(0, Box::new(Disk { size, below: None }));
        }
        towers.move_disks(13, 0, 1);
        while let Some(disk) = towers.take(1) {
            sizes += disk.size;
        }
    }
    println!("{} {}", towers.moves, sizes);
}
