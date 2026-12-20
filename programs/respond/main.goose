// Respond: build a response to each request, write it out as JSON, and drop both.
import std;
import os;

let NAME_CHARS = "abcdefghijklmnopqrstuvwxyz\"\\";
let SKU_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

struct Item { sku: u8[], quantity: i64, price: i64 }
struct Response { id: i64, user: u8[], items: Item[] }

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn below(state: u64&, n: i64) -> i64 {
    return (next_random(state) % n as u64) as i64;
}

fn random_text(state: u64&, chars: u8[:], length: i64) -> u8[] {
    var text: u8[>..] = [];
    for i in length { text.push(chars[below(state, chars.len)]); }
    return text;
}

fn random_items(state: u64&, count: i64) -> Item[] {
    var items: Item[>..] = [];
    for i in count {
        items.push(Item {
            sku: random_text(state, SKU_CHARS, 4 + below(state, 5)),
            quantity: 1 + below(state, 5),
            price: 100 + below(state, 99900),
        });
    }
    return items;
}

fn request(state: u64&) -> Response {
    return Response {
        id: below(state, 1000000),
        user: random_text(state, NAME_CHARS, 3 + below(state, 8)),
        items: random_items(state, 1 + below(state, 8)),
    };
}

fn append_quoted(out: u8[>..]&, text: u8[:]) {
    out.push('"');
    for c in text {
        if c == '"' || c == '\\' { out.push('\\'); }
        out.push(c);
    }
    out.push('"');
}

fn to_json(out: u8[>..]&, response: Response&) {
    format(out, "{\"id\":", response.id, ",\"user\":");
    append_quoted(out, response.user);
    out.append(",\"items\":[");
    var total = 0;
    for item, i in response.items {
        if i > 0 { out.push(','); }
        out.append("{\"sku\":");
        append_quoted(out, item.sku);
        format(out, ",\"qty\":", item.quantity, ",\"price\":", item.price, "}");
        total += item.quantity * item.price;
    }
    format(out, "],\"total\":", total, "}");
}

fn main() {
    let requests, ok = parse_int(args()[1]);
    guard ok else { abort("usage: respond N"); }
    var state: u64 = 0;
    var bytes = 0;
    var hash: u64 = 0xcbf29ce484222325;
    for r in requests {
        let response = request(state);
        var json: u8[>..] = [];
        to_json(json, response);
        bytes += json.len;
        // FNV-1a.
        for c in json { hash = (hash ^ c) * 0x100000001b3; }
    }
    print(bytes);
    print(hash);
}
