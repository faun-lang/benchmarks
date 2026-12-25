//! Hashes: digests and checksums of a file with the sha2, blake3, crc32fast
//! and adler2 crates.

use std::error::Error;
use std::io::Read;

use sha2::{Digest, Sha256, Sha512};

// Each digest is of the last digest and the input.
fn sha2_file<D: Digest>(bytes: &[u8], rounds: u64) -> String {
    let mut last = Vec::new();
    for _ in 0..rounds {
        last = D::new()
            .chain_update(&last)
            .chain_update(bytes)
            .finalize()
            .to_vec();
    }
    hex(&last)
}

fn blake3_file(bytes: &[u8], rounds: u64) -> String {
    let mut last = Vec::new();
    for _ in 0..rounds {
        let mut hasher = blake3::Hasher::new();
        hasher.update(&last).update(bytes);
        last = hasher.finalize().as_bytes().to_vec();
    }
    hex(&last)
}

// Each checksum continues from the last.
fn crc32_file(bytes: &[u8], rounds: u64) -> String {
    let mut hasher = crc32fast::Hasher::new();
    for _ in 0..rounds {
        hasher.update(bytes);
    }
    hasher.finalize().to_string()
}

fn adler32_file(bytes: &[u8], rounds: u64) -> String {
    let mut adler = adler2::Adler32::new();
    for _ in 0..rounds {
        adler.write_slice(bytes);
    }
    adler.checksum().to_string()
}

// A digest for each record of 64 bytes, joined into one.
fn sha256_records(bytes: &[u8], rounds: u64) -> String {
    let mut last = Vec::new();
    for _ in 0..rounds {
        let mut all = Sha256::new_with_prefix(&last);
        for record in bytes.as_chunks::<64>().0 {
            all.update(Sha256::digest(record));
        }
        last = all.finalize().to_vec();
    }
    hex(&last)
}

fn blake3_records(bytes: &[u8], rounds: u64) -> String {
    let mut last = Vec::new();
    for _ in 0..rounds {
        let mut all = blake3::Hasher::new();
        all.update(&last);
        for record in bytes.as_chunks::<64>().0 {
            all.update(blake3::hash(record).as_bytes());
        }
        last = all.finalize().as_bytes().to_vec();
    }
    hex(&last)
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|byte| format!("{byte:02x}")).collect()
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut arguments = std::env::args().skip(1);
    let case = arguments.next().ok_or("no case")?;
    let rounds = arguments.next().ok_or("no rounds")?.parse()?;
    let mut bytes = Vec::new();
    std::io::stdin().read_to_end(&mut bytes)?;
    let result = match case.as_str() {
        "sha256-file" => sha2_file::<Sha256>(&bytes, rounds),
        "sha512-file" => sha2_file::<Sha512>(&bytes, rounds),
        "blake3-file" => blake3_file(&bytes, rounds),
        "crc32-file" => crc32_file(&bytes, rounds),
        "adler32-file" => adler32_file(&bytes, rounds),
        "sha256-records" => sha256_records(&bytes, rounds),
        "blake3-records" => blake3_records(&bytes, rounds),
        _ => return Err("unknown case".into()),
    };
    println!("{result}");
    Ok(())
}
