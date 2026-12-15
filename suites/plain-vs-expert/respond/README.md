# Respond

Builds a response to each request, of an id, a name and a list of items, and writes it out as JSON. It measures building a record of strings and lists only to drop it.

The size is how many requests. `main.c` and `main.rs` build the response and then write it. `expert.c` and `expert.rs` write the JSON without building the response at all. Zig builds the response and then writes it, as `main.c` does.
