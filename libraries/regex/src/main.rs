// Regular expressions: searches a text, or its lines, for one pattern.

use regex::bytes::Regex;
use std::io::Read;

fn pattern(case: &str) -> &'static str {
    match case {
        "literal" => "GET /static/404",
        "rare-literal" => "psscmetmml",
        "alternation" => "zitwaxa|psscmetmml|jskehre|tnqchxdn|rasjntnlzu",
        "words" => "[a-z]+",
        "sized-words" => "[a-z]{8,11}",
        "suffix" => "[a-z]+qum",
        "capitals" => "[A-Z][a-z]+ [a-z]+,",
        "address" => r"([0-9]{1,3}\.){3}[0-9]{1,3}",
        "request" => r#""GET /[a-z]+/[0-9]+ HTTP/1\.1" (404|500)"#,
        "lines" => r"/(docs|blog)/[0-9]+ .* 500 [0-9]+$",
        "replace" => "[0-9]+",
        "captures" => r#""([A-Z]+) ([^ ]+) HTTP/1\.1" ([0-9]+)"#,
        _ => panic!("unknown case {case}"),
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let (case, rounds) = (args[1].as_str(), args[2].parse::<usize>().unwrap());
    let mut text = Vec::new();
    std::io::stdin().read_to_end(&mut text).unwrap();
    let mut total = 0;
    if case == "compile" {
        for round in 0..rounds {
            let regex = Regex::new(&format!(r"([a-z]+|[0-9]{{1,3}}\.)*x{round}")).unwrap();
            total += regex.is_match(b"abcx1") as usize;
        }
    } else {
        let regex = Regex::new(pattern(case)).unwrap();
        for round in 0..rounds {
            let text = &text[round..];
            total += match case {
                "lines" => std::str::from_utf8(text)
                    .unwrap()
                    .lines()
                    .filter(|line| regex.is_match(line.as_bytes()))
                    .count(),
                "replace" => regex.replace_all(text, &b"#"[..]).len(),
                "captures" => regex
                    .captures_iter(text)
                    .map(|groups| {
                        groups
                            .iter()
                            .skip(1)
                            .flatten()
                            .map(|group| group.len())
                            .sum::<usize>()
                    })
                    .sum(),
                _ => regex.find_iter(text).map(|found| found.len() + 1).sum(),
            };
        }
    }
    println!("{total}");
}
