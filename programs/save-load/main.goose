// Save and load: change players at random, save them all as text, and load them back.
import std;
import os;
import slice_pool;

let ITEM_NAMES = ["sword", "shield", "bow", "arrow", "potion", "scroll", "ring", "amulet",
                  "helmet", "boots", "gloves", "cloak", "lantern", "rope", "map", "key"];

// A player's name and items are views of the text it was loaded from, or of
// `ITEM_NAMES`, and its list of items is a run of a round's pool.
struct Player { name: const u8[:], level: i64, gold: i64, x: i64, y: i64, items: const u8[:][:] }

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn below(state: u64&, n: i64) -> i64 { return (next_random(state) % n as u64) as i64; }

fn change(players: Player[:], items: slice_pool<const u8[:]>&, state: u64&) {
    let p .= players[below(state, players.len)];
    match below(state, 5) {
        0 => {
            p.x += below(state, 21) - 10;
            p.y += below(state, 21) - 10;
        },
        1 => { p.gold += below(state, 1000) - 400; },
        2 => {
            p.items = items.realloc_slice(p.items, p.items.len + 1);
            p.items[p.items.len - 1] = ITEM_NAMES[below(state, 16)];
        },
        3 => {
            if p.items.len > 0 {
                items.free_slice(p.items[..1]);
                p.items = p.items[1..];
            }
        },
        _ => { p.level += 1; },
    }
}

fn save(players: Player[:], text: u8[>..]&) {
    for p in players {
        format(text, p.name, " ", p.level, " ", p.gold, " ", p.x, " ", p.y, " ");
        join(text, p.items, ",");
        text.push('\n');
    }
}

fn number(field: u8[:]) -> i64 {
    let value, ok = parse_int(field);
    guard ok else { abort(str("malformed number: ", field)); }
    return value;
}

fn load(text: const u8[:], players: Player[>..]&, items: slice_pool<const u8[:]>&) {
    // Every line ends in a newline, and a line may end in a space.
    each_split(text[..text.len - 1], '\n') {
        let fields = split(it, ' ');
        guard fields.len == 6 else { abort(str("malformed player: ", it)); }
        var player = Player {
            name: fields[0], level: number(fields[1]), gold: number(fields[2]),
            x: number(fields[3]), y: number(fields[4]), ..
        };
        if fields[5].len > 0 {
            let names = split(fields[5], ',');
            player.items = items.alloc_slice(names.len);
            for name, i in names { player.items[i] = name; }
        }
        players.push(player);
    };
}

// Loads the players from `text`, changes them and saves them to `saved`.
fn play(text: const u8[:], n: i64, state: u64&, saved: u8[>..]&) {
    var items = slice_pool<const u8[:]> {};
    var players: Player[>..] = [];
    load(text, players, items);
    for i in n { change(players, items, state); }
    save(players, saved);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: save-load N"); }
    var state: u64 = 0;
    var names: u8[>..] = [];
    var players: Player[>..] = [];
    for i in n {
        let start = names.len;
        for j in 3 + below(state, 8) { names.push('a' + below(state, 26) as u8); }
        players.push(Player { name: names[start..], level: 1, gold: 100, .. });
    }
    var text: u8[>..] = [];
    save(players, text);

    for round in 20 {
        var saved: u8[>..] = [];
        play(text, n, state, saved);
        text.clear();
        text.append(saved);
    }

    var hash: u64 = 14695981039346656037;
    for byte in text { hash = (hash ^ byte) * 1099511628211; }
    print("bytes ", text.len);
    print("hash ", hash);
}
