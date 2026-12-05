#!/usr/bin/env python3
"""Check or fix the blank-line rules in GDScript function bodies, above documented members, before assert blocks, and after the file doc."""

import re
import sys

SPACED = re.compile(r"^\s+(if|for|while|match|return|await)\b")
EMIT = re.compile(r"^\s+[\w.\[\]]*\.emit\(")
ASSERT = re.compile(r"^\s+assert\w*\(")
CONTINUATION = re.compile(r"^\s+(elif\b|else\s*:)")
FUNCTION = re.compile(r"^\s*(static\s+)?func\s")
GROUP = re.compile(r"^@export_(group|subgroup|category)\b")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
CLASS_ANNOTATION = re.compile(r"^\s*@(tool|icon|abstract|static_unload)\b")
MEMBER = re.compile(
    r"^\s*(signal|enum|const|var|func|class|static|@export\w*|@rpc\w*|@warning_ignore\w*|@onready)\b"
)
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


def needs_blank(line, previous):
    if previous is None or previous.rstrip().endswith(":"):
        return False

    if CONTINUATION.match(line):
        return False

    if ASSERT.match(line):
        return not ASSERT.match(previous)

    if EMIT.match(line):
        return not EMIT.match(previous)

    if EMIT.match(previous):
        return True

    if SPACED.match(line):
        return True

    return indent_of(previous) > indent_of(line)


def needs_blank_above_doc(line, previous):
    if not line.startswith("##") or previous is None:
        return False

    previous = previous.strip()

    if not previous or previous.startswith("#"):
        return False

    return not GROUP.match(previous)


def opens_block(line):
    return STRINGS.sub("", line).split("#", 1)[0].rstrip().endswith(":")


def needs_blank_above_comment(line, previous):
    if previous is None or opens_block(previous):
        return False

    return indent_of(previous) >= indent_of(line)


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


def find_inserts(lines):
    inserts = set()
    depth = 0
    previous_code = None
    comment_start = None
    comment_pending = False

    for index, line in enumerate(lines):
        stripped = line.strip()
        inside_expression = depth > 0
        depth += bracket_delta(line)

        if not stripped:
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            comment_start = None
            comment_pending = False
            continue

        if indent_of(line) == 0 and needs_blank_above_doc(line, lines[index - 1] if index else None):
            inserts.add(index)

        if indent_of(line) == 0 or FUNCTION.match(line):
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            comment_start = None
            comment_pending = False
            continue

        if inside_expression:
            if depth == 0:
                previous_code = line

            continue

        if stripped.startswith("#"):
            if comment_start is None:
                comment_start = index
                comment_pending = needs_blank_above_comment(line, previous_code)

            continue

        anchor = index if comment_start is None else comment_start

        if CONTINUATION.match(line):
            comment_pending = False

        if comment_pending or needs_blank(line, previous_code):
            inserts.add(anchor)

        previous_code = line
        comment_start = None
        comment_pending = False

    if comment_pending:
        inserts.add(comment_start)

    return sorted(inserts)


def main(arguments):
    fix = "--fix" in arguments
    paths = [argument for argument in arguments if argument != "--fix"]
    failed = False

    for path in paths:
        with open(path) as handle:
            lines = handle.read().split("\n")

        inserts = sorted(set(find_inserts(lines) + find_file_doc_wedges(lines)))

        if not inserts:
            continue

        if fix:
            for index in reversed(inserts):
                lines.insert(index, "")

            with open(path, "w") as handle:
                handle.write("\n".join(lines))

            continue

        failed = True

        for index in inserts:
            print(f"{path}:{index + 1}: add a blank line above: {lines[index].strip()}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
