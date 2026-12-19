// Towers: solve the towers of Hanoi again and again, each pile a linked stack of disks.
import std;
import os;

struct Disk { size: i64, below: Disk? }

// A run's disks live in an array of their own, freed when the run ends.
struct Towers { disks: Disk[>..]&, piles: (Disk?)[3], moves: i64 }

fn put(t: Towers&, pile: i64, disk: Disk&) {
    let top = t.piles[pile];
    if top {
        if disk.size > top.size { abort("a larger disk on a smaller one"); }
    }
    disk.below .= top;
    t.piles[pile] .= disk;
}

fn take(t: Towers&, pile: i64) -> Disk? {
    let disk = t.piles[pile];
    guard disk else { return null; }
    t.piles[pile] .= disk.below;
    return disk;
}

recursive fn move(t: Towers&, disks: i64, from: i64, to: i64) {
    if disks == 0 { return; }
    let via = 3 - from - to;
    move(t, disks - 1, from, via);
    let disk = take(t, from);
    guard disk else { abort("an empty pile"); }
    put(t, to, disk);
    t.moves++;
    move(t, disks - 1, via, to);
}

fn main() {
    let runs, ok = parse_int(args()[1]);
    guard ok else { abort("usage: towers RUNS"); }
    var moves = 0;
    var sizes = 0;
    for run in runs {
        var disks: Disk[>..] = [];
        var t = Towers { disks: disks, piles: [null, null, null], moves: 0 };
        var size = run + 12;
        while size >= run {
            put(t, 0, t.disks.push(Disk { size: size, below: null }));
            size--;
        }
        move(t, 13, 0, 1);
        while true {
            let disk = take(t, 1);
            guard disk else { break; }
            sizes += disk.size;
        }
        moves += t.moves;
    }
    print(moves, " ", sizes);
}
