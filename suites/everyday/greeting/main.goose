import os;

fn main() {
    let given = args();
    let name = if given.len > 1 { given[1] } else { "stranger" };
    print("Hello, ", name, "!");
}
