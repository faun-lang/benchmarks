// Towers: solve the towers of Hanoi for 13 disks, each disk a linked node, as many times as asked.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/towers.h (MIT), changed to take its number of iterations as an argument and to build and move the tower on other piles in each run.
import std;
import os;

// The disks of a run live in one grow-only array, each linked to the disk
// below it.
struct TowersDisk { size: i64, next: TowersDisk? }

struct Towers { disks: TowersDisk[>..]&, piles: (TowersDisk?)[3], moves_done: i64 }

fn push_disk(t: Towers&, disk: TowersDisk&, pile: i64) {
    let top = t.piles[pile];
    if top {
        if disk.size >= top.size { write_stderr("Cannot put a big disk on a smaller one\n"); exit(1); }
    }
    disk.next .= top;
    t.piles[pile] .= disk;
}

fn pop_disk_from(t: Towers&, pile: i64) -> TowersDisk& {
    let top = t.piles[pile];
    guard top else { write_stderr("Attempting to remove a disk from an empty pile\n"); exit(1); }
    t.piles[pile] .= top.next;
    top.next .= null;
    return top;
}

fn move_top_disk(t: Towers&, from_pile: i64, to_pile: i64) {
    push_disk(t, pop_disk_from(t, from_pile), to_pile);
    t.moves_done++;
}

fn build_tower_at(t: Towers&, pile: i64, disks: i64) {
    var i = disks;
    while i >= 0 {
        push_disk(t, t.disks.push(TowersDisk { size: i, next: null }), pile);
        i--;
    }
}

recursive fn move_disks(t: Towers&, disks: i64, from_pile: i64, to_pile: i64) {
    if disks == 1 {
        move_top_disk(t, from_pile, to_pile);
    } else {
        let other_pile = (3 - from_pile) - to_pile;
        move_disks(t, disks - 1, from_pile, other_pile);
        move_top_disk(t, from_pile, to_pile);
        move_disks(t, disks - 1, other_pile, to_pile);
    }
}

// Which piles the tower is built on and moved to turns with each run, so
// that no two runs are alike.
fn benchmark(run: i64) -> i64 {
    let from_pile = run % 3;
    let to_pile = (run + 1) % 3;
    var disks: TowersDisk[>..] = [];
    var t = Towers { disks: disks, piles: [null, null, null], moves_done: 0 };
    build_tower_at(t, from_pile, 13);
    move_disks(t, 13, from_pile, to_pile);
    return t.moves_done;
}

fn main() {
    let iterations, ok = parse_int(args()[1]);
    guard ok else { abort("usage: towers ITERATIONS"); }
    var total = 0;
    for run in iterations {
        let result = benchmark(run);
        guard result == 8191 else { print("Benchmark failed with incorrect result"); exit(1); }
        total += result;
    }
    print("ok\n", total);
}
