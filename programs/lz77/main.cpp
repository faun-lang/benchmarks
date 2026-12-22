// LZ77: compress generated log text, finding matches through a hash table, decompress it, and check the round trip.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <print>
#include <span>
#include <string>
#include <string_view>
#include <vector>

using Bytes = std::vector<std::uint8_t>;

constexpr std::string_view phrase = "GET /api/v2/frame?engine=bitters&pass=deferred&page=";

struct Random {
    std::uint64_t state = 0;

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }
};

// Lines of the phrase and a digit, and now and then eight bytes of noise.
Bytes generate(std::size_t length) {
    Bytes text;
    text.reserve(length + 64);
    Random random;
    while (text.size() < length) {
        std::uint64_t r = random.next();
        if (r % 4 != 0) {
            text.insert(text.end(), phrase.begin(), phrase.end());
            text.push_back('0' + r / 4 % 10);
            text.push_back('\n');
        } else {
            for (int i = 0; i < 8; i++) text.push_back(r >> 8 * i);
        }
    }
    text.resize(length);
    return text;
}

std::size_t hash(std::span<const std::uint8_t> bytes) {
    std::uint32_t word = bytes[0] | bytes[1] << 8 | bytes[2] << 16 | std::uint32_t(bytes[3]) << 24;
    return word * 2654435761u >> 16;
}

// Runs of up to 128 literal bytes, each after its length less one.
void put_literals(Bytes& out, std::span<const std::uint8_t> bytes) {
    while (!bytes.empty()) {
        std::size_t run = std::min<std::size_t>(bytes.size(), 128);
        out.push_back(run - 1);
        out.insert(out.end(), bytes.begin(), bytes.begin() + run);
        bytes = bytes.subspan(run);
    }
}

// A match is 128 plus its length less 4, then its distance back, low byte first.
Bytes compress(std::span<const std::uint8_t> text) {
    Bytes out;
    out.reserve(text.size() + text.size() / 128 + 1);
    std::vector<std::uint32_t> last(65536);
    std::size_t start = 0, at = 0;
    while (at + 4 <= text.size()) {
        std::size_t h = hash(text.subspan(at));
        std::size_t candidate = last[h];
        last[h] = at;
        std::size_t distance = at - candidate, length = 0;
        if (distance > 0 && distance < 65536) {
            while (length < 131 && at + length < text.size() && text[candidate + length] == text[at + length])
                length++;
        }
        if (length < 4) {
            at++;
            continue;
        }
        put_literals(out, text.subspan(start, at - start));
        out.push_back(128 + length - 4);
        out.push_back(distance);
        out.push_back(distance >> 8);
        at += length;
        start = at;
    }
    put_literals(out, text.subspan(start));
    return out;
}

// `length` is the text's.
Bytes decompress(std::span<const std::uint8_t> in, std::size_t length) {
    Bytes out;
    out.reserve(length);
    for (std::size_t at = 0; at < in.size();) {
        std::size_t tag = in[at];
        if (tag < 128) {
            out.insert(out.end(), in.begin() + at + 1, in.begin() + at + tag + 2);
            at += tag + 2;
        } else {
            std::size_t distance = in[at + 1] | in[at + 2] << 8;
            // Byte by byte, since a match may overlap what it copies.
            for (std::size_t i = 0; i < tag - 128 + 4; i++) out.push_back(out[out.size() - distance]);
            at += 3;
        }
    }
    return out;
}

int main(int argc, char** argv) {
    std::size_t mib = argc > 1 ? std::stoul(argv[1]) : 1;
    Bytes text = generate(mib << 20);
    Bytes compressed = compress(text);
    if (decompress(compressed, text.size()) != text) {
        std::println(stderr, "the round trip changed the text");
        return 1;
    }
    std::println("{}", compressed.size());
}
