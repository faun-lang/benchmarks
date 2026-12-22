// Group by: one function that groups anything, used on purchases twice.

use std::cmp::Reverse;
use std::collections::HashMap;
use std::hash::Hash;
use std::io;

fn group_by<T, K: Eq + Hash>(items: &[T], key: impl Fn(&T) -> K) -> HashMap<K, Vec<&T>> {
    let mut groups: HashMap<K, Vec<&T>> = HashMap::new();
    for item in items {
        groups.entry(key(item)).or_default().push(item);
    }
    groups
}

struct Purchase {
    customer: String,
    item: String,
    cents: u64,
}

fn parse(line: &str) -> Option<Purchase> {
    let words: Vec<&str> = line.split(' ').collect();
    let [customer, item, cents] = words[..] else {
        return None;
    };
    Some(Purchase {
        customer: customer.to_string(),
        item: item.to_string(),
        cents: cents.parse().ok()?,
    })
}

fn main() -> io::Result<()> {
    let mut purchases = Vec::new();
    for line in io::stdin().lines() {
        purchases.push(parse(&line?).expect("malformed purchase"));
    }

    let mut spending: Vec<_> = group_by(&purchases, |purchase| purchase.customer.clone())
        .into_iter()
        .map(|(customer, bought)| {
            let cents: u64 = bought.iter().map(|purchase| purchase.cents).sum();
            (Reverse(cents), customer)
        })
        .collect();
    spending.sort_unstable();
    for (Reverse(cents), customer) in spending.iter().take(3) {
        println!("{customer} spent {cents}");
    }

    let mut lengths: Vec<_> = group_by(&purchases, |purchase| purchase.item.len())
        .into_iter()
        .map(|(length, bought)| (length, bought.len()))
        .collect();
    lengths.sort_unstable();
    for (length, count) in lengths {
        println!("{count} items of {length} letters");
    }
    Ok(())
}
