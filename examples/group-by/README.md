# Group by

Groups purchases by who made them, and then the same purchases by how long the item's name is, with one function for both. It takes any list and any way of getting a key from an item, as long as keys can be looked up in a map.

Faun's standard library has that function, `Map.grouped`. C, Rust and Go write their own. C has no generics, so it groups the way its own `qsort` sorts: by taking the size of an item and a function that compares two of them.

The size is the number of purchases.
