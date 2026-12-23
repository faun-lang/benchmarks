// Baskets: add up each small order by product in a hash map of its own, and price it.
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
    guard ok else { abort("usage: baskets N"); }
    var products = 0;
    var free_items: u64 = 0;
    var total: u64 = 0;
    for order in count as u64 {
        var basket = dictionary<u64, u64> {};
        let lines = mix(9 * order) % 8 + 1;
        for line in lines {
            let r = mix(9 * order + line + 1);
            basket.update(r % 30, 0) { it += (r >> 32) % 3 + 1; };
        }
        products += basket.count;
        basket.each() { product, quantity =>
            free_items += quantity / 3;
            total += (quantity - quantity / 3) * (99 + 50 * product);
        };
    }
    print("products ", products, "\nfree ", free_items, "\ntotal ", total);
}
