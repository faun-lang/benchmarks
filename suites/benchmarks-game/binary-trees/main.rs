// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// contributed by the Rust Project Developers
// contributed by TeXitoi
// *reset*
//
// Each node in a Box of its own, where the game's takes them from
// typed_arena's arenas, so that the program needs no crate.

struct Tree {
    children: Option<(Box<Tree>, Box<Tree>)>,
}

fn item_check(t: &Tree) -> i32 {
    match &t.children {
        None => 1,
        Some((l, r)) => 1 + item_check(l) + item_check(r),
    }
}

fn bottom_up_tree(depth: i32) -> Box<Tree> {
    let children = if depth > 0 {
        Some((bottom_up_tree(depth - 1), bottom_up_tree(depth - 1)))
    } else {
        None
    };
    Box::new(Tree { children })
}

fn inner(depth: i32, iterations: i32) -> String {
    let mut chk = 0;
    for _ in 1..iterations + 1 {
        let a = bottom_up_tree(depth);
        chk += item_check(&a);
    }
    format!("{}\t trees of depth {}\t check: {}", iterations, depth, chk)
}

fn main() {
    let n = std::env::args_os()
        .nth(1)
        .and_then(|s| s.into_string().ok())
        .and_then(|n| n.parse().ok())
        .unwrap_or(10);
    let min_depth = 4;
    let max_depth = if min_depth + 2 > n { min_depth + 2 } else { n };

    {
        let depth = max_depth + 1;
        let tree = bottom_up_tree(depth);

        println!(
            "stretch tree of depth {}\t check: {}",
            depth,
            item_check(&tree)
        );
    }

    let long_lived_tree = bottom_up_tree(max_depth);

    let messages = (min_depth..max_depth + 1)
        .filter(|&d| d % 2 == 0)
        .map(|depth| {
            let iterations = 1 << ((max_depth - depth + min_depth) as u32);
            inner(depth, iterations)
        })
        .collect::<Vec<_>>();

    for message in messages.into_iter() {
        println!("{}", message);
    }

    println!(
        "long lived tree of depth {}\t check: {}",
        max_depth,
        item_check(&long_lived_tree)
    );
}
