// Save and load: change players at random, save them all as text, and load them back.

use std::fmt::Write;

const ITEM_NAMES: [&str; 16] = [
    "sword", "shield", "bow", "arrow", "potion", "scroll", "ring", "amulet", "helmet", "boots",
    "gloves", "cloak", "lantern", "rope", "map", "key",
];

struct Player {
    name: String,
    level: i64,
    gold: i64,
    x: i64,
    y: i64,
    items: Vec<String>,
}

struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }

    fn below(&mut self, n: usize) -> usize {
        (self.next() % n as u64) as usize
    }
}

fn change(players: &mut [Player], random: &mut Random) {
    let player = &mut players[random.below(players.len())];
    match random.below(5) {
        0 => {
            player.x += random.below(21) as i64 - 10;
            player.y += random.below(21) as i64 - 10;
        }
        1 => player.gold += random.below(1000) as i64 - 400,
        2 => player.items.push(ITEM_NAMES[random.below(16)].to_string()),
        3 => {
            if !player.items.is_empty() {
                player.items.remove(0);
            }
        }
        _ => player.level += 1,
    }
}

fn save(players: &[Player]) -> String {
    let mut text = String::new();
    for p in players {
        let items = p.items.join(",");
        writeln!(
            text,
            "{} {} {} {} {} {items}",
            p.name, p.level, p.gold, p.x, p.y
        )
        .unwrap();
    }
    text
}

fn parse(line: &str) -> Option<Player> {
    let mut fields = line.split(' ');
    let mut field = || fields.next();
    Some(Player {
        name: field()?.to_string(),
        level: field()?.parse().ok()?,
        gold: field()?.parse().ok()?,
        x: field()?.parse().ok()?,
        y: field()?.parse().ok()?,
        items: match field()? {
            "" => Vec::new(),
            items => items.split(',').map(String::from).collect(),
        },
    })
}

fn load(text: &str) -> Vec<Player> {
    text.lines()
        .map(|line| parse(line).expect("malformed player"))
        .collect()
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = Random(0);
    let mut players: Vec<Player> = (0..n)
        .map(|_| {
            let length = 3 + random.below(8);
            let name = (0..length)
                .map(|_| (b'a' + random.below(26) as u8) as char)
                .collect();
            Player {
                name,
                level: 1,
                gold: 100,
                x: 0,
                y: 0,
                items: Vec::new(),
            }
        })
        .collect();

    let mut text = save(&players);
    for _ in 0..20 {
        players = load(&text);
        for _ in 0..n {
            change(&mut players, &mut random);
        }
        text = save(&players);
    }

    let hash = text.bytes().fold(14695981039346656037u64, |h, byte| {
        (h ^ byte as u64).wrapping_mul(1099511628211)
    });
    println!("bytes {}\nhash {hash}", text.len());
}
