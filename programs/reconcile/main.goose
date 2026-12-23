// Reconcile: settle invoices in a hash map against payments, and add up what is still owed.
import std;
import os;
import dictionary;

fn mix(i: u64) -> u64 {
    var z = i + 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let count, ok = parse_int(args()[1]);
    guard ok else { abort("usage: reconcile N"); }
    let n = count as u64;
    var unpaid = dictionary<u64, u64> {};
    for i in n { unpaid.insert(mix(i), i % 1000 + 1); }

    var sent = n;
    var settled = 0;
    var mistaken = 0;
    for j in 4 * n {
        if j % 2 == 0 {
            unpaid.insert(mix(sent), sent % 1000 + 1);
            sent++;
        }
        let r = mix(4 * n + j);
        let number = mix(r % sent);
        let paid = (r >> 32) % 1000 + 1;
        let owed = unpaid.get(number);
        if !owed {
            mistaken++;
        } else if owed > paid {
            unpaid.insert(number, owed - paid);
        } else {
            unpaid.remove(number);
            settled++;
        }
    }

    var owing: u64 = 0;
    var checksum: u64 = 0;
    unpaid.each() { number, owed =>
        owing += owed;
        checksum += number * owed;
    };
    print("settled ", settled, "\nmistaken ", mistaken);
    print("unpaid ", unpaid.count, "\nowing ", owing, " ", checksum);
}
