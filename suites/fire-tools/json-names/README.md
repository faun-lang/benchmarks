# JSON names

Parses a JSON document from standard input and prints the `name` of each object in its `items`, a line each, as `jq -r '.items[].name'` does. It measures a parser building a tree of many small objects and strings, and writing many short lines.

The size is how many items the document holds, 49,931 being just under 1 MiB, as in Fire's task. Faun uses the [json](https://github.com/faun-lang/json) library, and C the parser written by hand in [formats/json](../../formats/json). Each reads the whole document before parsing it.
