// Shopping cart: change a cart, save it, and go back to what was saved.
import std;
import os;

struct Item { name: u8[..24], quantity: u64 }

fn add(cart: Item[>..<]&, name: u8[:], quantity: u64) {
    for &item in cart {
        if item.name == name { item.quantity += quantity; return; }
    }
    var item = Item { name: "", quantity: quantity };
    format(item.name, name);
    cart.push(item);
}

fn remove(cart: Item[>..<]&, name: u8[:]) {
    cart.retain() { it.name != name };
}

fn show(out: u8[>..]&, cart: Item[:]) {
    if cart.len == 0 { out.append("nothing"); }
    for item, i in cart {
        if i > 0 { out.append(", "); }
        format(out, item.name, " ", item.quantity);
    }
}

fn main() {
    var cart: Item[>..<] = [];
    // The saved carts, one after another on a stack, and how long each is.
    var saved: Item[>..<] = [];
    var lengths: i64[>..<] = [];
    var line: u8[>..] = [];
    while read_line(line) {
        let words = split(line, ' ');
        if words.len == 3 && words[0] == "add" {
            let quantity, ok = parse_uint(words[2]);
            add(cart, words[1], if ok { quantity } else { 0 });
        } else if words.len == 2 && words[0] == "remove" {
            remove(cart, words[1]);
        } else if words.len == 1 && words[0] == "save" {
            saved.append(cart);
            lengths.push(cart.len);
        } else if words.len == 1 && words[0] == "undo" && lengths.len > 0 {
            let length = lengths.pop();
            cart.clear();
            cart.append(saved[^length..]);
            saved.pop_n(length);
        }
        line.clear();
    }
    var out: u8[>..] = [];
    out.append("in the cart: ");
    show(out, cart);
    out.append("\nlast saved: ");
    let last = if lengths.len > 0 { lengths[lengths.len - 1] } else { 0 };
    show(out, saved[^last..]);
    out.push('\n');
    write_stdout(out);
}
