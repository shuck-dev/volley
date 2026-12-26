"""Find where the file doc and declarations spread over several lines need a blank line."""

import re

from spacing.line_text import ANNOTATION, MEMBER, bracket_delta, indent_of, opens_block

SPREAD_DECLARATION = re.compile(r"^(?:(?:@\w+(?:\([^)]*\))?|static)\s+)*(const|var|enum)\b")
LOCAL_SPREAD_DECLARATION = re.compile(
    r"^\s+(?:(?:@\w+(?:\([^)]*\))?|static)\s+)*(const|var|enum)\b"
)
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


def find_spread_declaration_inserts(lines):
    """Return indexes needing a blank line around a declaration whose value runs over several lines."""
    inserts = []
    depths = []
    depth = 0

    for line in lines:
        depths.append(depth)
        depth += bracket_delta(line)

    index = 0

    while index < len(lines):
        line = lines[index]
        indent = indent_of(line)
        pattern = LOCAL_SPREAD_DECLARATION if indent > 0 else SPREAD_DECLARATION

        if not line.strip() or depths[index] > 0 or not pattern.match(line):
            index += 1
            continue

        depth = bracket_delta(line)

        if depth <= 0:
            index += 1
            continue

        end = index

        while depth > 0 and end + 1 < len(lines):
            end += 1
            depth += bracket_delta(lines[end])

        start = index

        if indent > 0:
            while start > 0 and attached_local_line(lines[start - 1], indent):
                start -= 1
        else:
            while start > 0 and TOP_ANNOTATION.match(lines[start - 1]):
                start -= 1

        if start > 0 and bunches(lines[start - 1]):
            previous = lines[start - 1]

            if indent == 0 or (
                indent_of(previous) == indent and not opens_block(previous)
            ):
                inserts.append(start)

        if end + 1 < len(lines):
            following = lines[end + 1]

            if indent == 0:
                if bunches(following):
                    inserts.append(end + 1)
            elif (
                indent_of(following) == indent
                and bunches(following)
                and not following.strip().startswith(")")
                and not following.strip().startswith("]")
                and not following.strip().startswith("}")
            ):
                inserts.append(end + 1)

        index = end + 1

    return inserts
