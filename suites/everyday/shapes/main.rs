// Shapes: add up the areas of the shapes described, a line each.

use std::io;
use std::num::ParseIntError;
use std::str::FromStr;

enum Shape {
    Square(u64),
    Rectangle(u64, u64),
    Triangle(u64, u64),
}

struct Malformed;

impl From<ParseIntError> for Malformed {
    fn from(_: ParseIntError) -> Malformed {
        Malformed
    }
}

impl FromStr for Shape {
    type Err = Malformed;

    fn from_str(line: &str) -> Result<Shape, Malformed> {
        let words: Vec<&str> = line.split(' ').collect();
        match words[..] {
            ["square", side] => Ok(Shape::Square(side.parse()?)),
            ["rectangle", width, height] => Ok(Shape::Rectangle(width.parse()?, height.parse()?)),
            ["triangle", base, height] => Ok(Shape::Triangle(base.parse()?, height.parse()?)),
            _ => Err(Malformed),
        }
    }
}

impl Shape {
    fn area(&self) -> u64 {
        match self {
            Shape::Square(side) => side * side,
            Shape::Rectangle(width, height) => width * height,
            Shape::Triangle(base, height) => base * height / 2,
        }
    }
}

fn main() -> io::Result<()> {
    let (mut total, mut bad) = (0, 0);
    for line in io::stdin().lines() {
        match line?.parse::<Shape>() {
            Ok(shape) => total += shape.area(),
            Err(Malformed) => bad += 1,
        }
    }
    println!("total area {total}\nbad lines {bad}");
    Ok(())
}
