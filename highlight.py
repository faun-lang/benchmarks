"""Colour source code as HTML, by the tree-sitter grammars in the dev shell.
GRAMMARS is a folder of them, each with its parser and its queries."""

import ctypes
import os
from functools import cache
from html import escape
from itertools import groupby
from pathlib import Path

from tree_sitter import Language, Parser, Query, QueryCursor

# Which class a capture's text is given, by the start of the capture's name.
# The first that fits is used, and what none fits is left plain.
CLASSES = [
    ("comment", "comment"),
    ("string", "string"),
    ("escape", "string"),
    ("constant.character", "string"),
    ("character", "string"),
    ("constant", "constant"),
    ("number", "constant"),
    ("float", "constant"),
    ("boolean", "constant"),
    ("keyword", "keyword"),
    # Older grammars name some keywords by what they do.
    ("conditional", "keyword"),
    ("repeat", "keyword"),
    ("exception", "keyword"),
    ("include", "keyword"),
    ("storageclass", "keyword"),
    ("type.qualifier", "keyword"),
    ("function", "function"),
    ("type", "type"),
    ("constructor", "type"),
    ("property", "property"),
    ("field", "property"),
    ("operator", "operator"),
    ("punctuation", "punctuation"),
]


@cache
def grammar(language):
    folder = Path(os.environ["GRAMMARS"]) / language
    function = getattr(ctypes.CDLL(str(folder / "parser")), f"tree_sitter_{language}")
    function.restype = ctypes.c_void_p
    # The bindings take a parser as a capsule of this name.
    capsule = ctypes.pythonapi.PyCapsule_New
    capsule.restype = ctypes.py_object
    capsule.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_void_p]
    loaded = Language(capsule(function(), b"tree_sitter.Language", None))
    return loaded, Query(loaded, (folder / "queries/highlights.scm").read_text())


def class_of(capture):
    for prefix, name in CLASSES:
        if capture.startswith(prefix):
            return name
    return ""


def highlighted(source, language):
    """`source` as HTML, each coloured stretch in a span of its class."""
    loaded, query = grammar(language)
    text = source.encode()
    tree = Parser(loaded).parse(text)
    # Grammars disagree on whether the first or last pattern to capture a node
    # wins, but not about which are plain: a later colour replaces an earlier
    # one, and plain replaces nothing.
    classes = {}
    matches = QueryCursor(query).matches(tree.root_node)
    for _, captures in sorted(matches, key=lambda match: match[0]):
        for capture, nodes in captures.items():
            for node in nodes:
                place = (node.start_byte, node.end_byte)
                classes[place] = class_of(capture) or classes.get(place, "")
    # A node inside another is painted over it.
    painted = [""] * len(text)
    for (start, end), name in sorted(
        classes.items(), key=lambda item: item[0][0] - item[0][1]
    ):
        painted[start:end] = [name] * (end - start)
    out, at = [], 0
    for name, stretch in groupby(painted):
        end = at + len(list(stretch))
        piece = escape(text[at:end].decode(), quote=False)
        out.append(f'<span class="{name}">{piece}</span>' if name else piece)
        at = end
    return "".join(out)
