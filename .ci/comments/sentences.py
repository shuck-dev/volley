"""Check that comment prose is whole sentences, with no semicolon, colon or run-on line."""

import re

from comments.references import TODO_MARKER
from comments.scan import (
    CODE_SPAN,
    comment_candidates,
    comment_pattern,
    comment_prose,
    trailing_comments,
)

SENTENCE_END = re.compile(r"[.!?][)\]}\"'`]*$")
SENTENCE_BREAK = re.compile(r"(?<!\be\.g)(?<!\bi\.e)(?<!\bvs)(?<!\betc)[.!?]\s+(?=[A-Z(\"'])")
URL = re.compile(r"\w+://\S*")
BBCODE_SPAN = re.compile(r"\[code\].*?\[/code\]")
DIGIT_COLON = re.compile(r"\d+(:\d+)+")
LONG_LINE = 100


def find_split_sentences(lines, path):
    candidates = comment_candidates(lines, path)
    found = []

    for index in range(len(lines) - 1):
        first = candidates[index]
        second = candidates[index + 1]

        if first is None or second is None:
            continue

        if first.group(1) != second.group(1) or first.group(2) != second.group(2):
            continue

        if not SENTENCE_END.search(first.group(3).rstrip()):
            found.append(index)

    return found


def find_unended_comments(lines, path):
    candidates = comment_candidates(lines, path, skip_commented_code=True)
    found = []

    for index, candidate in enumerate(candidates):
        if candidate is None or SENTENCE_END.search(candidate.group(3).rstrip()):
            continue

        following = candidates[index + 1] if index + 1 < len(candidates) else None

        if (
            following is not None
            and following.group(1) == candidate.group(1)
            and following.group(2) == candidate.group(2)
        ):
            continue

        found.append(index)

    return found


def find_semicolons(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is not None and ";" in CODE_SPAN.sub("", candidate.group(3)):
            found.append(index)

    return found


def has_prose_colon(comment):
    """Whether a comment match holds a colon outside a code span,
    BBCode span, URL, digits and todo marker."""
    prose = TODO_MARKER.sub("", CODE_SPAN.sub("", comment.group(3)), count=1)

    if comment.group(2) == "##":
        prose = BBCODE_SPAN.sub("", prose)

    return ":" in DIGIT_COLON.sub("", URL.sub("", prose))


def find_colons(lines, path):
    found = []
    pattern = comment_pattern(path)

    for index, candidate in enumerate(comment_candidates(lines, path, skip_commented_code=True)):
        if candidate is not None and has_prose_colon(candidate):
            found.append(index)

    for index, text in trailing_comments(lines, path):
        comment = comment_prose(text, pattern, True)

        if comment is not None and has_prose_colon(comment) and index not in found:
            found.append(index)

    return sorted(found)


def find_long_multi_sentence(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is None or len(lines[index].rstrip()) <= LONG_LINE:
            continue

        if SENTENCE_BREAK.search(CODE_SPAN.sub("Code", candidate.group(3))):
            found.append(index)

    return found
