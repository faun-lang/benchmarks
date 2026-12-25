// Flate: compresses or decompresses an input, or reads or writes an archive.

use flate2::Compression;
use flate2::read::ZlibDecoder;
use flate2::write::ZlibEncoder;
use std::io::{Cursor, Read, Write};
use zip::write::SimpleFileOptions;
use zip::{CompressionMethod, ZipArchive, ZipWriter};

/// Whether the input shrank, since the two libraries differ in how far.
fn is_smaller(packed: &[u8], data: &[u8]) -> usize {
    (packed.len() < data.len()) as usize
}

fn packed(data: &[u8], level: Compression) -> usize {
    let mut encoder = ZlibEncoder::new(Vec::new(), level);
    encoder.write_all(data).unwrap();
    is_smaller(&encoder.finish().unwrap(), data)
}

fn unpacked(input: &[u8], round: usize) -> usize {
    let mut data = Vec::new();
    ZlibDecoder::new(input).read_to_end(&mut data).unwrap();
    data.len() + round
}

fn read(input: &[u8]) -> usize {
    let mut archive = ZipArchive::new(Cursor::new(input)).unwrap();
    let mut total = 0;
    for index in 0..archive.len() {
        let mut data = Vec::new();
        archive
            .by_index(index)
            .unwrap()
            .read_to_end(&mut data)
            .unwrap();
        total += data.len();
    }
    total
}

fn written(data: &[u8]) -> usize {
    let options = SimpleFileOptions::default().compression_method(CompressionMethod::Deflated);
    let mut archive = ZipWriter::new(Cursor::new(Vec::new()));
    for (index, block) in data.chunks_exact(20000).enumerate() {
        archive
            .start_file(format!("logs/{index}.txt"), options)
            .unwrap();
        archive.write_all(block).unwrap();
    }
    is_smaller(archive.finish().unwrap().get_ref(), data)
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let (case, rounds) = (args[1].as_str(), args[2].parse::<usize>().unwrap());
    let mut input = Vec::new();
    std::io::stdin().read_to_end(&mut input).unwrap();
    let mut total = 0;
    for round in 0..rounds {
        total += match case.split('-').next().unwrap() {
            "decompress" => unpacked(&input, round),
            "fastest" => packed(&input[round..], Compression::fast()),
            "default" => packed(&input[round..], Compression::default()),
            "smallest" => packed(&input[round..], Compression::best()),
            "unzip" => read(&input[round..]),
            "zip" => written(&input[round..]),
            _ => panic!("unknown case {case}"),
        };
    }
    println!("{total}");
}
