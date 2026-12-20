// CSV stats: print the mean and standard deviation of each column of weather readings.
import std;
import math;
import os;

// An array cannot hold growable arrays, so every reading is kept in one,
// in row order, with the column it is from.
struct Reading { column: i64, value: f64 }

fn main() {
    // The whole file is read first, so the names are part of it.
    var text: u8[>..] = [];
    read_stdin(text);
    let header, rows, found = split_once(trim_end(text), '\n');
    guard found else { abort("no readings"); }
    let titles = split(header, ',');
    let names = titles[2..];

    var readings: Reading[>..] = [];
    each_split(rows, '\n') {
        let fields = split(it, ',');
        for field, i in fields[2..min(fields.len, names.len + 2)] {
            if field.len > 0 {
                let value, ok = parse_flt(field);
                guard ok else { abort(str("malformed reading: ", it)); }
                readings.push(Reading { column: i, value: value });
            }
        }
    };

    for name, column in names {
        var count = 0;
        var sum = 0.0;
        for reading in readings {
            if reading.column == column { count += 1; sum += reading.value; }
        }
        let mean = sum / count as f64;
        var squares = 0.0;
        for reading in readings {
            if reading.column == column { squares += (reading.value - mean) * (reading.value - mean); }
        }
        var line: u8[>..] = [];
        line.append(name);
        line.append(" mean ");
        format_flt(line, mean, 3);
        line.append(" sd ");
        format_flt(line, sqrt(squares / count as f64), 3);
        print(line, " of ", count);
    }
}
