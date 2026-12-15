// Access log: find the pages that a web server sent the most for.
import std;
import os;
import dictionary;

struct Request { path: const u8[:], status: u64, bytes: u64 }

// A line such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
fn parse(line: const u8[:]) -> Request, bool {
    let none = Request { .. };
    let parts = split(line, '"');
    guard parts.len == 3 else { return none, false; }
    let words = split(parts[1], ' ');
    let status, sent, found = split_once(trim(parts[2]), ' ');
    guard words.len == 3 && found else { return none, false; }
    let code, code_ok = parse_uint(status);
    guard code_ok && code <= 65535 else { return none, false; }
    if sent == "-" { return Request { path: words[1], status: code, bytes: 0 }, true; }
    let bytes, bytes_ok = parse_uint(sent);
    guard bytes_ok else { return none, false; }
    return Request { path: words[1], status: code, bytes: bytes }, true;
}

struct Page { requests: i64, bytes: u64 }
struct Row { path: const u8[:], page: Page }

fn main() {
    // The whole log is read first, so each page's key is part of it.
    var text: u8[>..] = [];
    read_stdin(text);
    var pages = dictionary<const u8[:], Page> {};
    var errors = 0;
    var unreadable = 0;
    each_split(trim_end(text), '\n') {
        let request, ok = parse(it);
        if !ok { unreadable++; }
        else {
            if request.status >= 500 { errors++; }
            pages.update(request.path, Page { requests: 0, bytes: 0 }) {
                it.requests += 1;
                it.bytes += request.bytes;
            };
        }
    };

    print(pages.count, " pages, ", errors, " errors, ", unreadable, " unreadable lines");
    var busiest: Row[>..] = [];
    pages.each() { path, page => busiest.push(Row { path: path, page: page }); };
    sort(busiest) { a, b => a.page.bytes > b.page.bytes || (a.page.bytes == b.page.bytes && compare(a.path, b.path) < 0) };
    for row in busiest[..min(busiest.len, 10)] { print(row.page.bytes, "\t", row.page.requests, "\t", row.path); }
}
