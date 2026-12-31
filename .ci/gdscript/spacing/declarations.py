"""Find where the file doc and statements spread over several lines need a blank line."""

import re

from spacing.line_text import (
    ANNOTATION,
    ASSERT,
    EMIT,
    MEMBER,
    TREE_ENTRY,
    bracket_delta,
    indent_of,
    opens_block,
)

SPREAD_DECLARATION = re.compile(r"^\s*(?:(?:@\w+(?:\([^)]*\))?|static)\s+)*(const|var|enum)\b")
CONTROL_HEADER = re.compile(r"^\s+(if|elif|else|for|while|match)\b")
GROUPED_CALLS = (ASSERT, EMIT, TREE_ENTRY)
TOP_ANNOTATION = re.compile(r"^@\w+(\(.*\))?\s*$")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
CLASS_ANNOTATION = re.compile(r"^\s*@(tool|icon|abstract|static_unload)\b")


def find_file_doc_wedges(lines):
    index = 0

    while index < len(lines):
        if lines[index].strip() == "":
            index += 1
            continue

        if CLASS_HEADER.match(lines[index]) or CLASS_ANNOTATION.match(lines[index]):
            index += 1
            continue

        break

    if index >= len(lines) or not lines[index].startswith("##"):
        return []

    while index < len(lines) and lines[index].startswith("##"):
        index += 1

    if index >= len(lines) or lines[index].strip() == "":
        return []

    if MEMBER.match(lines[index]):
        return []

    return [index]


def bunches(line):
    return bool(line.strip()) and not line.startswith("#")


def attached_local_line(line, indent):
    if indent_of(line) != indent:
        return False

    stripped = line.strip()

    return stripped.startswith("#") or bool(ANNOTATION.match(line))


def statement_end(lines, start):
    depth = bracket_delta(lines[start])
    end = start

    while depth > 0 and end + 1 < len(lines):
        end += 1
        depth += bracket_delta(lines[end])

    return end


def takes_spread_rule(lines, start, end):
    line = lines[start]

    if SPREAD_DECLARATION.match(line):
        return True

    if indent_of(line) == 0:
        return False

    continues_line = start > 0 and lines[start - 1].rstrip().endswith("\\")

    return not (continues_line or CONTROL_HEADER.match(line) or opens_block(lines[end]))


def keeps_together(first, second):
    return any(call.match(first) and call.match(second) for call in GROUPED_CALLS)


def attached_start(lines, index):
    indent = indent_of(lines[index])
    start = index

    if indent > 0:
        while start > 0 and attached_local_line(lines[start - 1], indent):
            start -= 1
    else:
        while start > 0 and TOP_ANNOTATION.match(lines[start - 1]):
            start -= 1

    return start


def needs_blank_above(lines, start, opening, statement_above):
    if start == 0 or not bunches(lines[start - 1]):
        return False

    indent = indent_of(opening)

    if indent == 0:
        return True

    previous = lines[start - 1]

    return (
        indent_of(previous) == indent
        and not opens_block(previous)
        and not keeps_together(statement_above, opening)
    )


def needs_blank_below(lines, end, opening):
    if end + 1 >= len(lines) or not bunches(lines[end + 1]):
        return False

    indent = indent_of(opening)

    if indent == 0:
        return True

    following = lines[end + 1]

    return indent_of(following) == indent and not keeps_together(opening, following)


def find_spread_statement_inserts(lines):
    """Return indexes needing a blank line around a statement that runs over several lines."""
    inserts = set()
    latest_statements = {}
    index = 0

    while index < len(lines):
        line = lines[index]
        stripped = line.strip()

        if not stripped or stripped.startswith("#"):
            index += 1
            continue

        indent = indent_of(line)
        statement_above = latest_statements.get(indent, "")
        latest_statements[indent] = line
        end = statement_end(lines, index)

        if end > index and takes_spread_rule(lines, index, end):
            start = attached_start(lines, index)

            if needs_blank_above(lines, start, line, statement_above):
                inserts.add(start)

            if needs_blank_below(lines, end, line):
                inserts.add(end + 1)

        index = end + 1

    return sorted(inserts)
