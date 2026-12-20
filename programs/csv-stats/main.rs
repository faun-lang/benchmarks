// CSV stats: print the mean and standard deviation of each column of weather readings.

use std::io;

fn main() -> io::Result<()> {
    let mut lines = io::stdin().lines();
    let header = lines.next().expect("no header")?;
    let names: Vec<&str> = header.split(',').skip(2).collect();
    let mut columns: Vec<Vec<f64>> = vec![Vec::new(); names.len()];
    for line in lines {
        let line = line?;
        for (values, field) in columns.iter_mut().zip(line.split(',').skip(2)) {
            if !field.is_empty() {
                values.push(field.parse().expect("malformed reading"));
            }
        }
    }

    for (name, values) in names.iter().zip(&columns) {
        let count = values.len() as f64;
        let mean = values.iter().sum::<f64>() / count;
        let squares: f64 = values
            .iter()
            .map(|value| (value - mean) * (value - mean))
            .sum();
        let sd = (squares / count).sqrt();
        println!("{name} mean {mean:.3} sd {sd:.3} of {}", values.len());
    }
    Ok(())
}
