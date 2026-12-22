// Access log: find the pages that a web server sent the most for.

use std::cmp::Reverse;
use std::collections::HashMap;
use std::io;

struct Request<'a> {
    path: &'a str,
    status: u16,
    bytes: u64,
}

/// A line such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
fn parse(line: &str) -> Option<Request<'_>> {
    let mut parts = line.split('"');
    let (_, request, result) = (parts.next()?, parts.next()?, parts.next()?);
    let mut words = request.split(' ');
    let (_, path, _) = (words.next()?, words.next()?, words.next()?);
    let (status, bytes) = result.trim().split_once(' ')?;
    if parts.next().is_some() || words.next().is_some() {
        return None;
    }
    Some(Request {
        path,
        status: status.parse().ok()?,
        bytes: if bytes == "-" { 0 } else { bytes.parse().ok()? },
    })
}

#[derive(Default)]
struct Page {
    requests: u64,
    bytes: u64,
}

fn main() -> io::Result<()> {
    let mut pages: HashMap<String, Page> = HashMap::new();
    let (mut errors, mut unreadable) = (0, 0);
    for line in io::stdin().lines() {
        let line = line?;
        let Some(request) = parse(&line) else {
            unreadable += 1;
            continue;
        };
        if request.status >= 500 {
            errors += 1;
        }
        let page = pages.entry(request.path.to_string()).or_default();
        page.requests += 1;
        page.bytes += request.bytes;
    }

    println!(
        "{} pages, {errors} errors, {unreadable} unreadable lines",
        pages.len()
    );
    let mut busiest: Vec<_> = pages.into_iter().collect();
    busiest.sort_unstable_by(|(a, x), (b, y)| (Reverse(x.bytes), a).cmp(&(Reverse(y.bytes), b)));
    for (path, page) in busiest.iter().take(10) {
        println!("{}\t{}\t{path}", page.bytes, page.requests);
    }
    Ok(())
}
