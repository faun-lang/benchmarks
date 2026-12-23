// Dead links: follow every address of a site through its redirects, to a page or to nothing.
import std;
import os;
import dictionary;

// How many redirects lead on from the target, and whether they end at a page.
fn follow(site: dictionary<const u8[:], const u8[:]>&, first: const u8[:]) -> i64, bool {
    var target = first;
    var followed = 0;
    while target != "-" {
        followed++;
        let next = site.get(target);
        guard next else { return followed, false; }
        target = next;
    }
    return followed, true;
}

fn main() {
    // Each address is a slice of the text, so none is copied.
    var text: u8[>..] = [];
    read_stdin(text);
    var site = dictionary<const u8[:], const u8[:]> {};
    each_split(trim_end(text), '\n') {
        let address, target, found = split_once(it, ' ');
        if found { site.insert(address, target); }
    };

    var pages = 0;
    var dead = 0;
    var redirects = 0;
    var longest = 0;
    site.each() { address, target =>
        let followed, reached = follow(site, target);
        if reached { pages++; } else { dead++; }
        redirects += followed;
        longest = max(longest, followed);
    };
    print("addresses ", site.count, "\npages reached ", pages, "\ndead ", dead);
    print("redirects followed ", redirects, "\nlongest ", longest);
}
