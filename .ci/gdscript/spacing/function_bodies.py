"""Find where a GDScript function body and the members around it need a blank line."""

import re

from spacing.line_text import (
    ASSERT,
    EMIT,
    MEMBER,
    STRINGS,
    TREE_ENTRY,
    bracket_delta,
    declares,
    indent_of,
    opens_block,
)

SPACED = re.compile(r"^\s+(if|for|while|match|return|await)\b")
AWAIT = re.compile(r"^\s+await\b")
CONTINUATION = re.compile(r"^\s+(elif\b|else\s*:)")
FUNCTION = re.compile(r"^\s*(static\s+)?func\s")
GROUP = re.compile(r"^@export_(group|subgroup|category)\b")
REGION = re.compile(r"^#(end)?region\b")
CONTINUED = (",", "(", "[", "{", "\\")


def continues_awaits(line, previous):
    if not AWAIT.match(line) or not AWAIT.match(previous):
        return False

    return indent_of(previous) == indent_of(line)


def needs_blank(line, previous, head=None):
    if previous is None or previous.rstrip().endswith(":"):
        return False

    if CONTINUATION.match(line):
        return False

    if ASSERT.match(line):
        return not ASSERT.match(head or previous)

    if EMIT.match(line):
        return not EMIT.match(previous)

    if EMIT.match(previous):
        return True

    if ASSERT.match(head or previous):
        return True

    if TREE_ENTRY.match(line):
        return not TREE_ENTRY.match(head or previous)

    if TREE_ENTRY.match(head or previous):
        return True

    if continues_awaits(line, head or previous):
        return False

    if SPACED.match(line):
        return True

    return indent_of(previous) > indent_of(line)


def needs_blank_above_var(line_declares, previous, head_declares, line):
    if previous is None or not line_declares or head_declares:
        return False

    code = STRINGS.sub("", previous).split("#", 1)[0].strip()

    if not code or code.endswith(CONTINUED):
        return False

    return indent_of(previous) == indent_of(line) and not opens_block(previous)


def needs_blank_above_doc(line, previous):
    if not line.startswith("##") or previous is None:
        return False

    previous = previous.strip()

    if not previous or previous.startswith("#"):
        return False

    return not GROUP.match(previous)


def comments_a_member(lines, index):
    line = lines[index]

    if not line.startswith("#") or line.startswith("##") or REGION.match(line) or index == 0:
        return False

    previous = lines[index - 1].strip()

    if not previous or previous.startswith("#") or GROUP.match(previous):
        return False

    while index < len(lines) and lines[index].startswith("#"):
        index += 1

    return index < len(lines) and bool(MEMBER.match(lines[index]) and lines[index][0] != "\t")


def needs_blank_above_comment(line, previous):
    if previous is None or opens_block(previous):
        return False

    return indent_of(previous) >= indent_of(line)


def find_inserts(lines):
    inserts = set()
    depth = 0
    previous_code = None
    statement_head = None
    head_declares = False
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
            statement_head = None
            comment_start = None
            comment_pending = False
            continue

        if indent_of(line) == 0 and (
            needs_blank_above_doc(line, lines[index - 1] if index else None)
            or comments_a_member(lines, index)
        ):
            inserts.add(index)

        if indent_of(line) == 0 or FUNCTION.match(line):
            if comment_pending:
                inserts.add(comment_start)

            previous_code = None
            statement_head = None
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

        line_declares = declares(lines, index)
        opens_step = comment_start is None and needs_blank_above_var(
            line_declares, previous_code, head_declares, line
        )

        if comment_pending or opens_step or needs_blank(line, previous_code, statement_head):
            inserts.add(anchor)

        previous_code = line
        statement_head = line
        head_declares = line_declares
        comment_start = None
        comment_pending = False

    if comment_pending:
        inserts.add(comment_start)

    return sorted(inserts)
