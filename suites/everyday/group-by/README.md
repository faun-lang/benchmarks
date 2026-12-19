# Group by

Groups purchases by who made them, and then the same purchases by how long the item's name is, with one function for both. It takes any list and any way of getting a key from an item, as long as keys can be looked up in a map.

Faun's standard library has that function, `Map.grouped`. C, C++, Rust, Go, Zig and Goose write their own. C++'s is a template that takes any function from an item to a key and groups into a `std::unordered_map`, as Rust's groups into a `HashMap`. Zig's takes the key's type when it compiles, and a string key takes a string map, since Zig's maps hash a string's contents only when asked to. C has no generics, so it groups the way its own `qsort` sorts: by taking the size of an item and a function that compares two of them. Goose's map holds no list, so its map gives each key's group a number, and the groups are then laid end to end in one array. The size is the number of purchases.
