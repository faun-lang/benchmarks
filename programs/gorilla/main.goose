// Gorilla: compress generated time series by delta-of-delta and XOR into bits, decompress it, and check the round trip.
import std;
import os;
import binary;

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Bits written into 64-bit words, most significant first.
struct Bits { length: i64, words: u64[>..] }

// The window of meaningful bits the last value wrote, as its leading and trailing zeros.
struct Window { leading: i64, trailing: i64 }

fn put(bits: Bits&, value: u64, width: i64) {
    let free = 64 - bits.length % 64;
    if free == 64 { bits.words.push(0); }
    let last = bits.words.len - 1;
    if width <= free {
        bits.words[last] |= value << (free - width);
    } else {
        bits.words[last] |= value >> (width - free);
        bits.words.push(value << (64 - (width - free)));
    }
    bits.length += width;
}

// A delta of delta between -63 and 64 takes 7 bits, up to 256 9 bits, up to 2048 12 bits, and any other 32.
fn put_delta(bits: Bits&, d: i64) {
    let field = d as! u64;
    if d == 0 {
        put(bits, 0, 1);
    } else if d >= -63 && d <= 64 {
        put(bits, 2, 2);
        put(bits, field & 0x7f, 7);
    } else if d >= -255 && d <= 256 {
        put(bits, 6, 3);
        put(bits, field & 0x1ff, 9);
    } else if d >= -2047 && d <= 2048 {
        put(bits, 14, 4);
        put(bits, field & 0xfff, 12);
    } else {
        put(bits, 15, 4);
        put(bits, field & 0xffffffff, 32);
    }
}

fn put_xor(bits: Bits&, x: u64, window: Window&) {
    if x == 0 {
        put(bits, 0, 1);
        return;
    }
    let leading = min(clz(x), 31);
    let trailing = ctz(x);
    if leading >= window.leading && trailing >= window.trailing {
        put(bits, 2, 2);
    } else {
        put(bits, 3, 2);
        put(bits, leading as u64, 5);
        put(bits, ((64 - leading - trailing) % 64) as u64, 6);
        window = Window { leading: leading, trailing: trailing };
    }
    put(bits, x >> window.trailing, 64 - window.leading - window.trailing);
}

fn get(words: u64[:], position: i64&, width: i64) -> u64 {
    let offset = position % 64;
    let free = 64 - offset;
    let index = position / 64;
    position += width;
    let word = words[index] << offset;
    if width <= free { return word >> (64 - width); }
    let rest = width - free;
    return word >> offset << rest | words[index + 1] >> (64 - rest);
}

fn get_signed(words: u64[:], position: i64&, width: i64) -> i64 {
    let field = get(words, position, width) as! i64;
    if field > 1 << (width - 1) { return field - (1 << width); }
    return field;
}

fn get_delta(words: u64[:], position: i64&) -> i64 {
    if get(words, position, 1) == 0 { return 0; }
    if get(words, position, 1) == 0 { return get_signed(words, position, 7); }
    if get(words, position, 1) == 0 { return get_signed(words, position, 9); }
    if get(words, position, 1) == 0 { return get_signed(words, position, 12); }
    return get_signed(words, position, 32);
}

fn get_xor(words: u64[:], position: i64&, window: Window&) -> u64 {
    if get(words, position, 1) == 0 { return 0; }
    if get(words, position, 1) == 1 {
        let leading = get(words, position, 5) as! i64;
        var length = get(words, position, 6) as! i64;
        if length == 0 { length = 64; }
        window = Window { leading: leading, trailing: 64 - leading - length };
    }
    return get(words, position, 64 - window.leading - window.trailing) << window.trailing;
}

fn compress(times: i64[:], values: f64[:], bits: Bits&) {
    put(bits, times[0] as! u64, 64);
    put(bits, binary::bits_of_f64(values[0]), 64);
    var delta = 0;
    var window = Window { leading: 64, trailing: 64 };
    for i in 1..times.len {
        let next = times[i] - times[i - 1];
        put_delta(bits, next - delta);
        delta = next;
        put_xor(bits, binary::bits_of_f64(values[i]) ^ binary::bits_of_f64(values[i - 1]), window);
    }
}

fn decompress(words: u64[:], times: i64[>..]&, values: f64[>..]&, n: i64) {
    var position = 0;
    times.push(get(words, position, 64) as! i64);
    var value = get(words, position, 64);
    values.push(binary::f64_of_bits(value));
    var delta = 0;
    var window = Window { leading: 0, trailing: 0 };
    for i in 1..n {
        delta += get_delta(words, position);
        times.push(times[i - 1] + delta);
        value ^= get_xor(words, position, window);
        values.push(binary::f64_of_bits(value));
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: gorilla SAMPLES"); }
    var state: u64 = 0;
    var time = 1700000000;
    var eighths = 80000;
    var times:  i64[>..] = [];
    var values: f64[>..] = [];
    for i in n {
        let r = next_random(state);
        if r % 16 < 12 {
            time += 60;
        } else if r % 16 < 15 {
            time += 40 + (r / 16 % 41) as i64;
        } else {
            time += 60 + (r / 16 % 4000) as i64;
        }
        let s = next_random(state);
        if s % 4 != 0 { eighths += (s / 4 % 33) as i64 - 16; }
        times.push(time);
        values.push(eighths / 8.0);
    }

    var bits = Bits { length: 0, words: [] };
    compress(times, values, bits);
    var restored_times:  i64[>..] = [];
    var restored_values: f64[>..] = [];
    decompress(bits.words, restored_times, restored_values, n);
    if restored_times != times || restored_values != values { abort("the round trip changed the samples"); }
    var checksum: u64 = 0;
    for i in n { checksum += restored_times[i] as! u64 ^ binary::bits_of_f64(restored_values[i]); }
    print(bits.length);
    print(checksum);
}
