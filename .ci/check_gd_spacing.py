#!/usr/bin/env python3
"""Check or fix Volley's blank-line rules in GDScript: inside function bodies (including above
a full-line comment), and above a documented member at the top level.

Also checks that no sentence runs across a comment line break: of two adjacent comment lines with
the same marker (# or ##) and indent, the first must end a sentence (a full stop, ! or ?, or a
closing bracket, quote or backtick after one). List items, headings and dividers, @tag lines,
code commented out with no space after the marker (#x = 1) and bare markers are not sentences
and pass. A split sentence cannot be
reflowed safely, so --fix reports it instead of changing it.

Usage: check_gd_spacing.py [--fix] FILE...
Exit 1 when any file breaks a rule (with --fix, when a split sentence remains).
"""

import re
import sys

SPACED = re.compile(r"^\s+(if|for|while|match|return|await)\b")
EMIT = re.compile(r"^\s+[\w.\[\]]*\.emit\(")
CONTINUATION = re.compile(r"^\s+(elif\b|else\s*:)")
FUNCTION = re.compile(r"^\s*(static\s+)?func\s")
GROUP = re.compile(r"^@export_(group|subgroup|category)\b")
COMMENT = re.compile(r"^(\t*)(##|#)(.*)$")
SENTENCE_END = re.compile(r"[.!?][)\]}\"'`]*$")
NOT_PROSE = re.compile(r"^\s*([-*+]\s|\d+[.)]\s|@|[^\w\s]*$|[-=#_*~]{3})")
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


def opens_block(line):
    return STRINGS.sub("", line).split("#", 1)[0].rstrip().endswith(":")


def needs_blank_above_comment(line, previous):
    if previous is None or opens_block(previous):
        return False

    return indent_of(previous) >= indent_of(line)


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


def comment_prose(line):
    match = COMMENT.match(line)

    if match is None or not match.group(3).startswith(" "):
        return None

    if NOT_PROSE.match(match.group(3)):
        return None

    return match


def find_split_sentences(lines):
    found = []

    for index in range(len(lines) - 1):
        first = comment_prose(lines[index])
        second = comment_prose(lines[index + 1])

        if first is None or second is None:
            continue

        if first.group(1) != second.group(1) or first.group(2) != second.group(2):
            continue

        if not SENTENCE_END.search(first.group(3).rstrip()):
            found.append(index)

    return found


def main(arguments):
    fix = "--fix" in arguments
    paths = [argument for argument in arguments if argument != "--fix"]
    failed = False

    for path in paths:
        with open(path) as handle:
            lines = handle.read().split("\n")

        inserts = find_inserts(lines)

        if fix and inserts:
            for index in reversed(inserts):
                lines.insert(index, "")

            with open(path, "w") as handle:
                handle.write("\n".join(lines))

        if not fix:
            for index in inserts:
                failed = True
                print(f"{path}:{index + 1}: add a blank line above: {lines[index].strip()}")

        for index in find_split_sentences(lines):
            failed = True
            print(f"{path}:{index + 1}: comment line ends mid-sentence, keep whole sentences per line: {lines[index].strip()}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
