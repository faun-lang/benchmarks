// Group by: one function that groups anything, used on purchases twice.
import std;
import os;
import dictionary;

// Group `items` by what `Key` gives each, and call `Visit` with each key and
// the items that have it. A map from each key to its group's number finds
// every item's group, and the groups are laid end to end in one array.
fn group_by<K, T, Key, Visit>(items: T[:]) {
    var numbers = dictionary<K, i64> {};
    var keys: K[>..] = [];
    var group_of: i64[>..] = [];
    for item in items {
        let key: K = Key(item);
        let number: i64 = numbers.get_or_insert(key, keys.len);
        if number == keys.len { keys.push(key); }
        group_of.push(number);
    }
    // Where each group starts, with room for the groups before it.
    var starts: i64[>..] = [];
    starts.push_n(0, keys.len + 1);
    for number in group_of { starts[number + 1] += 1; }
    for i in keys.len { starts[i + 1] += starts[i]; }
    var grouped: T[>..] = [];
    grouped.push_n(default<T>(), items.len);
    var filled = copy(starts);
    for item, i in items {
        let number = group_of[i];
        grouped[filled[number]] = item;
        filled[number] += 1;
    }
    for key, number in keys { Visit(key, grouped[starts[number]..starts[number + 1]]); }
}

struct Purchase { customer: const u8[:], item: const u8[:], cents: i64 }

fn customer(purchase: Purchase) -> const u8[:] { purchase.customer }
fn item_length(purchase: Purchase) -> i64 { purchase.item.len }

struct Spender { customer: const u8[:], cents: i64 }
struct Length { letters: i64, count: i64 }

fn main() {
    var text: u8[>..] = [];
    read_stdin(text);
    var purchases: Purchase[>..] = [];
    each_split(trim_end(text), '\n') {
        let words = split(it, ' ');
        guard words.len == 3 else { abort(str("malformed purchase: ", it)); }
        let cents, ok = parse_int(words[2]);
        guard ok else { abort(str("malformed purchase: ", it)); }
        purchases.push(Purchase { customer: words[0], item: words[1], cents: cents });
    };

    var spenders: Spender[>..] = [];
    group_by<const u8[:]>(purchases, customer) { name, bought =>
        spenders.push(Spender { customer: name, cents: fold(bought, 0) { total, purchase => total + purchase.cents } });
    };
    sort(spenders) { a, b => a.cents > b.cents || (a.cents == b.cents && compare(a.customer, b.customer) < 0) };
    for spender in spenders[..min(spenders.len, 3)] { print(spender.customer, " spent ", spender.cents); }

    var lengths: Length[>..] = [];
    group_by<i64>(purchases, item_length) { letters, bought =>
        lengths.push(Length { letters: letters, count: bought.len });
    };
    sort(lengths) { a, b => a.letters < b.letters };
    for length in lengths { print(length.count, " items of ", length.letters, " letters"); }
}
