"""Syntax-only Swift check via tree-sitter (no type checking)."""
import pathlib
import sys

from tree_sitter import Language, Parser
import tree_sitter_swift

ROOT = pathlib.Path(__file__).resolve().parents[1]
language = Language(tree_sitter_swift.language())
try:
    parser = Parser(language)
except TypeError:  # older binding
    parser = Parser()
    parser.language = language

problems = 0
for path in sorted(ROOT.rglob("*.swift")):
    source = path.read_bytes()
    tree = parser.parse(source)

    def walk(node):
        global problems
        if node.type == "ERROR" or node.is_missing:
            row, col = node.start_point
            snippet = source[node.start_byte:node.end_byte][:80].decode("utf-8", "replace").replace("\n", " ")
            print(f"FAIL {path.relative_to(ROOT)}:{row + 1}:{col + 1} {node.type} {snippet!r}")
            problems += 1
        for child in node.children:
            walk(child)

    walk(tree.root_node)
    if tree.root_node.has_error is False:
        print(f"ok   {path.relative_to(ROOT)}")

print(f"\n{problems} syntax problem(s)")
sys.exit(1 if problems else 0)
