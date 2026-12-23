// Varint: write signed numbers as ZigZag varints and read them back.
import std;
import os;

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: varint COUNT"); }
    var bytes: u8[>..] = [];
    var state = 1;
    for i in n {
        state = state * 48271 % 2147483647;
        let width = 1 << (1 + state % 31);
        let x = state % width - width / 2;
        var value = if x >= 0 { 2 * x } else { -2 * x - 1 };
        while value >= 128 {
            bytes.push(((value & 127) | 128) as u8);
            value = value >> 7;
        }
        bytes.push(value as u8);
    }

    var total = 0;
    var byte_sum = 0;
    var value = 0;
    var shift = 0;
    for byte in bytes {
        byte_sum += byte;
        value |= ((byte & 127) as i64) << shift;
        if byte < 128 {
            total += (if (value & 1) == 0 { value / 2 } else { -(value / 2) - 1 });
            shift = 0;
            value = 0;
        } else {
            shift += 7;
        }
    }
    print(bytes.len, " ", byte_sum, " ", total);
}
