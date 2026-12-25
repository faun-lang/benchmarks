# Protobuf

Compares Faun's [protobuf](https://github.com/faun-lang/protobuf) with [prost](https://docs.rs/prost).

- **`decode-orders`** reads a thousand purchases, which have text, nested messages, an enum, a oneof and a map, and totals what their items cost.
- **`decode-series`** reads fifteen series of a thousand readings, each three lists of packed numbers, and sums the numbers.
- **`encode-orders`, `encode-series`** write those messages.

Every message follows its size. Round `r`, counting from zero, puts a message with only the number `r` in front of the others. `inputs.py` prints the messages.

[`orders.proto`](orders.proto) defines them. `orders.fn` is what the library's `protoc-gen-faun` writes for it, and Rust's program has the types that prost's generator would write. Faun's types also keep fields that are not in the definition, which prost drops. Faun's text and bytes may stay where they are in the input, where prost copies them.
