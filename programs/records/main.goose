// Records: log events of four kinds, and add the log up ten times.
import std;
import os;

enum Event {
    Tick,
    Move { id: i32, dx: i16, dy: i16 },
    Say { id: i32, word: u8[] },
    Quit { id: i32, code: u8 },
}

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn below(state: u64&, n: i64) -> i64 {
    return (next_random(state) % n as u64) as i64;
}

fn random_word(state: u64&) -> u8[] {
    var word: u8[>..] = [];
    for i in 4 + below(state, 12) { word.push(('a' + below(state, 26)) as u8); }
    return word;
}

fn log_event(log: Event..[>..]&, state: u64&) {
    let kind = below(state, 8);
    if kind < 4 {
        log.push(Event.Move {
            id: below(state, 100000) as i32,
            dx: (below(state, 201) - 100) as i16,
            dy: (below(state, 201) - 100) as i16,
        });
    } else if kind < 6 {
        log.push(Event.Say { id: below(state, 100000) as i32, word: random_word(state) });
    } else if kind < 7 {
        log.push(Event.Quit { id: below(state, 100000) as i32, code: below(state, 256) as u8 });
    } else {
        log.push(Event.Tick);
    }
}

fn weight(e: Event..&, pass: i64) -> i64 {
    match e {
        Tick => { return 1; },
        Move m => { return m.id + pass * m.dx + m.dy; },
        Say s => { return s.id + pass * s.word.len + s.word[0]; },
        Quit q => { return q.id + pass * q.code; },
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: records N"); }
    var state: u64 = 0;
    var log: Event..[>..] = [];
    for i in n { log_event(log, state); }
    var total = 0;
    for pass in 10 {
        for e in log { total += weight(e, pass); }
    }
    print(total);
}
