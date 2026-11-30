#!/usr/bin/env python3
"""Check or fix Volley's blank-line rules in GDScript: inside function bodies, and above
a documented member at the top level.

Usage: check_gd_spacing.py [--fix] FILE...
Exit 1 when any file breaks a rule (without --fix).
"""

import re
import sys

SPACED = re.compile(r"^\s+(if|for|while|match|return|await)\b")
EMIT = re.compile(r"^\s+[\w.\[\]]*\.emit\(")
CONTINUATION = re.compile(r"^\s+(elif\b|else\s*:)")
FUNCTION = re.compile(r"^\s*(static\s+)?func\s")
GROUP = re.compile(r"^@export_(group|subgroup|category)\b")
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


def find_inserts(lines):
    inserts = []
    depth = 0
    previous_code = None
    comment_start = None

    for index, line in enumerate(lines):
        stripped = line.strip()
        inside_expression = depth > 0
        depth += bracket_delta(line)

        if not stripped:
            previous_code = None
            comment_start = None
            continue

        if indent_of(line) == 0 and needs_blank_above_doc(line, lines[index - 1] if index else None):
            inserts.append(index)

        if indent_of(line) == 0 or FUNCTION.match(line):
            previous_code = None
            comment_start = None
            continue

        if inside_expression:
            if depth == 0:
                previous_code = line

            continue

        if stripped.startswith("#"):
            if comment_start is None:
                comment_start = index

            continue

        anchor = index if comment_start is None else comment_start

        if needs_blank(line, previous_code):
            inserts.append(anchor)

        previous_code = line
        comment_start = None

    return inserts


def main(arguments):
    fix = "--fix" in arguments
    paths = [argument for argument in arguments if argument != "--fix"]
    failed = False

    for path in paths:
        with open(path) as handle:
            lines = handle.read().split("\n")

        inserts = find_inserts(lines)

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
