// Savings: add interest to every account in a hash map, month after month.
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
    guard ok else { abort("usage: savings N"); }
    let n = count as u64;
    var accounts = dictionary<u64, u64> {};
    for i in n { accounts.insert(mix(i), 100 * (i % 1000 + 1)); }

    let deposits = n / 100;
    for month in 120 as u64 {
        for k in deposits {
            let r = mix(n + month * deposits + k);
            accounts.update(mix(r % n), 0) { it += (r >> 32) % 10000 + 1; };
        }
        accounts.each() { number, balance => balance += balance / 1000; };
    }

    var total: u64 = 0;
    var checksum: u64 = 0;
    accounts.each() { number, balance =>
        total += balance;
        checksum += number * balance;
    };
    print("accounts ", accounts.count, "\ntotal ", total, "\nchecksum ", checksum);
}
