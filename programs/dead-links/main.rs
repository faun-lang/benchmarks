// Dead links: follow every address of a site through its redirects, to a page or to nothing.
use std::collections::HashMap;
use std::io::{self, Read};

fn main() -> io::Result<()> {
    let mut text = String::new();
    io::stdin().read_to_string(&mut text)?;
    let mut site = HashMap::new();
    for line in text.lines() {
        if let Some((address, target)) = line.split_once(' ') {
            site.insert(address, target);
        }
    }

    let (mut pages, mut dead, mut redirects, mut longest) = (0, 0, 0u64, 0);
    for &first in site.values() {
        let mut target = first;
        let mut followed = 0;
        let reached = loop {
            if target == "-" {
                break true;
            }
            followed += 1;
            match site.get(target) {
                Some(&next) => target = next,
                None => break false,
            }
        };
        if reached {
            pages += 1;
        } else {
            dead += 1;
        }
        redirects += followed;
        longest = longest.max(followed);
    }
    println!(
        "addresses {}\npages reached {pages}\ndead {dead}",
        site.len()
    );
    println!("redirects followed {redirects}\nlongest {longest}");
    Ok(())
}
