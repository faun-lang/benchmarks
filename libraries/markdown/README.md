# Markdown

Compares Faun's [markdown](https://github.com/faun-lang/markdown) with [comrak](https://docs.rs/comrak) and [pulldown-cmark](https://docs.rs/pulldown-cmark).

Each case writes a document as HTML and counts its tags:

- **`tree-readmes`, `tree-dense`** compare with comrak, which builds a tree of the document, as Faun's library does.
- **`stream-readmes`, `stream-dense`** compare with pulldown-cmark, which gives the document as a stream of events and writes those.

The `readmes` are those of [the programs](../../programs) here: long paragraphs of prose with some code and links. The `dense` document has markup in every line, in lists, quotes, tables and headings, and letters beyond ASCII. `inputs.py` prints both.

Round `r`, counting from zero, puts a paragraph of `r` in front of the document, so that each round has a value of its own.

All three have GitHub's tables, strikethrough and task lists turned on, and keep raw HTML and every URL.
