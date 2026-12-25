// PNG: decodes a file, or encodes an image of 640 by 480.

use png::{BitDepth, ColorType, Compression, Decoder, Encoder, Transformations};
use std::io::{Cursor, Read};

fn decoded(file: &[u8], round: usize) -> usize {
    let mut decoder = Decoder::new(Cursor::new(file));
    decoder.set_transformations(Transformations::EXPAND | Transformations::STRIP_16);
    let mut reader = decoder.read_info().unwrap();
    let mut pixels = vec![0; reader.output_buffer_size().unwrap()];
    reader.next_frame(&mut pixels).unwrap();
    pixels.get(round * 1000).copied().unwrap_or(0) as usize + pixels.len()
}

/// Whether the file is smaller than its samples, since the two libraries differ
/// in how far.
fn encoded(samples: &mut [u8], round: usize, level: Compression) -> usize {
    samples[round] = 7;
    let mut file = Vec::new();
    let mut encoder = Encoder::new(&mut file, 640, 480);
    encoder.set_color(if samples.len() == 640 * 480 * 4 {
        ColorType::Rgba
    } else {
        ColorType::Rgb
    });
    encoder.set_depth(BitDepth::Eight);
    encoder.set_compression(level);
    let mut writer = encoder.write_header().unwrap();
    writer.write_image_data(samples).unwrap();
    writer.finish().unwrap();
    (file.len() < samples.len()) as usize
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let (case, rounds) = (args[1].as_str(), args[2].parse::<usize>().unwrap());
    let mut input = Vec::new();
    std::io::stdin().read_to_end(&mut input).unwrap();
    let mut total = 0;
    for round in 0..rounds {
        total += match case.split('-').next().unwrap() {
            "decode" => decoded(&input, round),
            "fastest" => encoded(&mut input, round, Compression::Fast),
            "default" => encoded(&mut input, round, Compression::Balanced),
            _ => panic!("unknown case {case}"),
        };
    }
    println!("{total}");
}
