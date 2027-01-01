"""Read the shape of one source line, such as its indent, bracket depth and declaration kind."""

import re

MEMBER = re.compile(
    r"^\s*(signal|enum|const|var|func|class|static"
    r"|@export\w*|@rpc\w*|@warning_ignore\w*|@onready)\b"
)
TREE_ENTRY = re.compile(r"^\s+(?:[\w.\[\]()]*\.)?(add_child|add_sibling|reparent)\(")
EMIT = re.compile(r"^\s+[\w.\[\]]*\.emit\(")
ASSERT = re.compile(r"^\s+assert\w*\(")
VAR_LINE = re.compile(r"^\s+var\s")
ANNOTATION = re.compile(r"^\s+@\w+(\(.*\))?\s*$")
STRINGS = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')


def indent_of(line):
    return len(re.match(r"\t*", line).group())


def bracket_delta(line):
    code = STRINGS.sub("", line).split("#", 1)[0]
    delta = 0

    for character in code:
        if character in "([{":
            delta += 1
        elif character in ")]}":
            delta -= 1

    return delta


def declares(lines, index):
    if VAR_LINE.match(lines[index]):
        return True

    if not ANNOTATION.match(lines[index]) or index + 1 >= len(lines):
        return False

    return bool(VAR_LINE.match(lines[index + 1]) or ANNOTATION.match(lines[index + 1]))


def opens_block(line):
    return STRINGS.sub("", line).split("#", 1)[0].rstrip().endswith(":")
