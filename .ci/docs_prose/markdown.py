"""Split a Markdown document into prose paragraphs with code, tables and headings removed."""

import bisect
import re

FENCE = re.compile(r"^\s{0,3}(`{3,}|~{3,})")
HEADING = re.compile(r"^\s{0,3}#{1,6}(\s|$)")
TABLE_ROW = re.compile(r"^\s*\|")
LINK_DEFINITION = re.compile(r"^\s{0,3}\[[^\]]+\]:\s")
LIST_MARKER = re.compile(r"^\s*([-*+]|\d+[.)])\s+")
BLOCKQUOTE = re.compile(r"^\s*>\s?")
INLINE_CODE = re.compile(r"`+[^`]*`+")
LINK_TARGET = re.compile(r"(\[[^\]]*\])\([^)]*\)")
AUTOLINK = re.compile(r"<https?://[^>]*>|https?://\S+")


def next_fence(line, open_fence):
    """Return the open fence as (character,
    length) after this line, or None when no fence is open."""

    if open_fence is None:
        match = FENCE.match(line)

        return (match.group(1)[0], len(match.group(1))) if match else None

    character, length = open_fence
    closing = re.match(r"^\s{0,3}(" + re.escape(character) + "{" + str(length) + r",})\s*$", line)

    return None if closing else open_fence


def prose_blocks(lines):
    """Yield (line numbers, text) paragraphs of prose,
    with code, tables, headings and link targets removed."""
    open_fence = None
    current = []

    def flush():
        if current:
            yield list(current)
            current.clear()

    for number, line in enumerate(lines, start=1):
        was_fenced = open_fence is not None
        open_fence = next_fence(line, open_fence)

        if was_fenced or open_fence is not None:
            yield from flush()
            continue

        if (
            HEADING.match(line)
            or TABLE_ROW.match(line)
            or LINK_DEFINITION.match(line)
            or not line.strip()
        ):
            yield from flush()
            continue

        if LIST_MARKER.match(line):
            yield from flush()

        text = LIST_MARKER.sub("", BLOCKQUOTE.sub("", line))
        text = INLINE_CODE.sub(" ", text)
        text = LINK_TARGET.sub(r"\1", text)
        text = AUTOLINK.sub(" ", text)
        current.append((number, text.strip()))

    yield from flush()


def joined(block):
    """Join a paragraph into one string and return it with the start offset of each line."""
    text = ""
    starts = []

    for number, piece in block:
        if text:
            text += " "

        starts.append(len(text))
        text += piece

    return text, starts


def line_at(block, starts, offset):
    return block[bisect.bisect_right(starts, offset) - 1][0]
