// Markdown: write documents as HTML with comrak, or with pulldown-cmark.

use pulldown_cmark::{Options, Parser, html};
use std::error::Error;

fn through_tree(document: &str) -> String {
    let mut options = comrak::Options::default();
    options.extension.table = true;
    options.extension.strikethrough = true;
    options.extension.tasklist = true;
    options.render.r#unsafe = true;
    comrak::markdown_to_html(document, &options)
}

fn streamed(document: &str) -> String {
    let extensions =
        Options::ENABLE_TABLES | Options::ENABLE_STRIKETHROUGH | Options::ENABLE_TASKLISTS;
    let mut written = String::new();
    html::push_html(&mut written, Parser::new_ext(document, extensions));
    written
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut arguments = std::env::args().skip(1);
    let case = arguments.next().ok_or("no case")?;
    let rounds: u64 = arguments.next().ok_or("no rounds")?.parse()?;
    let document = std::io::read_to_string(std::io::stdin())?;
    let to_html = match case.as_str() {
        "tree-readmes" | "tree-dense" => through_tree,
        "stream-readmes" | "stream-dense" => streamed,
        _ => return Err("unknown case".into()),
    };
    let tags: usize = (0..rounds)
        .map(|round| to_html(&format!("{round}\n\n{document}")))
        .map(|html| html.bytes().filter(|&byte| byte == b'<').count())
        .sum();
    println!("{tags}");
    Ok(())
}
