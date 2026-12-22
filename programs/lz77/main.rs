// LZ77: compress generated log text, finding matches through a hash table, decompress it, and check the round trip.

const PHRASE: &[u8] = b"GET /api/v2/frame?engine=bitters&pass=deferred&page=";

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// Lines of the phrase and a digit, and now and then eight bytes of noise.
fn generate(length: usize) -> Vec<u8> {
    let mut text = Vec::with_capacity(length + 64);
    let mut state = 0;
    while text.len() < length {
        let r = next_random(&mut state);
        if r % 4 != 0 {
            text.extend_from_slice(PHRASE);
            text.push(b'0' + (r / 4 % 10) as u8);
            text.push(b'\n');
        } else {
            text.extend_from_slice(&r.to_le_bytes());
        }
    }
    text.truncate(length);
    text
}

fn hash(bytes: &[u8]) -> usize {
    let word = u32::from_le_bytes(bytes[..4].try_into().unwrap());
    (word.wrapping_mul(2654435761) >> 16) as usize
}

/// Runs of up to 128 literal bytes, each after its length less one.
fn put_literals(out: &mut Vec<u8>, bytes: &[u8]) {
    for run in bytes.chunks(128) {
        out.push((run.len() - 1) as u8);
        out.extend_from_slice(run);
    }
}

/// A match is 128 plus its length less 4, then its distance back, low byte first.
fn compress(text: &[u8]) -> Vec<u8> {
    let mut out = Vec::with_capacity(text.len() + text.len() / 128 + 1);
    let mut last = vec![0u32; 65536];
    let (mut start, mut at) = (0, 0);
    while at + 4 <= text.len() {
        let h = hash(&text[at..]);
        let candidate = last[h] as usize;
        last[h] = at as u32;
        let distance = at - candidate;
        let mut length = 0;
        if distance > 0 && distance < 65536 {
            while length < 131
                && at + length < text.len()
                && text[candidate + length] == text[at + length]
            {
                length += 1;
            }
        }
        if length < 4 {
            at += 1;
            continue;
        }
        put_literals(&mut out, &text[start..at]);
        out.extend_from_slice(&[
            (128 + length - 4) as u8,
            distance as u8,
            (distance >> 8) as u8,
        ]);
        at += length;
        start = at;
    }
    put_literals(&mut out, &text[start..]);
    out
}

/// `length` is the text's.
fn decompress(input: &[u8], length: usize) -> Vec<u8> {
    let mut out = Vec::with_capacity(length);
    let mut at = 0;
    while at < input.len() {
        let tag = input[at] as usize;
        if tag < 128 {
            out.extend_from_slice(&input[at + 1..at + tag + 2]);
            at += tag + 2;
        } else {
            let distance = input[at + 1] as usize | (input[at + 2] as usize) << 8;
            // Byte by byte, since a match may overlap what it copies.
            for _ in 0..tag - 128 + 4 {
                out.push(out[out.len() - distance]);
            }
            at += 3;
        }
    }
    out
}

fn main() {
    let mib: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let text = generate(mib << 20);
    let compressed = compress(&text);
    assert!(
        decompress(&compressed, text.len()) == text,
        "the round trip changed the text"
    );
    println!("{}", compressed.len());
}
