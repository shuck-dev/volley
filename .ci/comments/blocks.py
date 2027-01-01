"""Check how comment blocks sit in a file, such as dividers, test headers and block length."""

import re

from comments.scan import (
    COMMENTED_CODE,
    DIRECTIVE,
    DOC_LINE,
    comment_candidates,
    gdscript_comments,
)

REGION_MARKER = re.compile(r"^(end)?region\b")
BLOCK_EXEMPT = re.compile(r"^\s*([^\w\s]*$|[-=#_*~]{3})")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
CLASS_ANNOTATION = re.compile(r"^\s*@(tool|icon|abstract|static_unload)\b")
SECTION_DIVIDER = re.compile(r"^#+\s*[-=_*~#]{3,}")
TEST_FILE = re.compile(r"(^|/)tests/(.*/)?test_[^/]*\.gd$")
TEST_COMMENT_ALLOWED = re.compile(r"^#+\s*(todo:|gdlint:|gdformat:)", re.IGNORECASE)
MAX_BLOCK_LINES = 2


def find_section_dividers(lines, path):
    if not path.endswith(".gd"):
        return []

    return [index for index, text in gdscript_comments(lines) if SECTION_DIVIDER.match(text)]


def comment_block_end(lines, start):
    index = start

    while index < len(lines) and lines[index].lstrip().startswith("#"):
        index += 1

    return index


def find_test_headers(lines, path):
    """The first line of each comment block in a test file's header area: any block ahead of the
    first extends or class_name, and later a block a blank line cuts off from what follows."""

    if TEST_FILE.search(path) is None:
        return []

    found = []
    index = 0
    seen_class_header = False

    while index < len(lines):
        line = lines[index]

        if CLASS_HEADER.match(line):
            seen_class_header = True
            index += 1
        elif line.strip() == "" or CLASS_ANNOTATION.match(line):
            index += 1
        elif line.lstrip().startswith("#"):
            end = comment_block_end(lines, index)
            detached = end >= len(lines) or lines[end].strip() == ""
            pragma_only = all(
                TEST_COMMENT_ALLOWED.match(block_line.lstrip()) for block_line in lines[index:end]
            )

            if (detached or not seen_class_header) and not pragma_only:
                found.append(index)

            index = end
        else:
            break

    return found


def find_long_file_headers(lines, path):
    found = []

    if not path.endswith(".gd"):
        return found

    index = 0
    seen_class_header = False

    while index < len(lines):
        if lines[index].strip() == "":
            index += 1
            continue

        if CLASS_HEADER.match(lines[index]):
            seen_class_header = True
            index += 1
            continue

        if CLASS_ANNOTATION.match(lines[index]):
            index += 1
            continue

        break

    if index >= len(lines) or not DOC_LINE.match(lines[index]):
        return found

    start = index

    while index < len(lines) and DOC_LINE.match(lines[index]):
        index += 1

    count = index - start
    followed_by_blank = index >= len(lines) or lines[index].strip() == ""

    if seen_class_header and not followed_by_blank:
        return found

    if count <= 2:
        return found

    found.append((start, count))

    return found


def counts_toward_block(match):
    """Whether a comment line is text, so it counts toward the block cap. Bullets,
    numbered lines and `#a` lines count."""
    text = match.group(3)

    if (
        text.startswith("!")
        or DIRECTIVE.match(text)
        or REGION_MARKER.match(text)
        or COMMENTED_CODE.match(text)
    ):
        return False

    return BLOCK_EXEMPT.match(text) is None


def find_long_comment_blocks(lines, path):
    """Comment blocks as (first line index,
    text line count) where a run of whole-line comments passes MAX_BLOCK_LINES.
    A run shares one indent and one marker, so `##` and `#` lines make separate blocks.
    A shebang, directive, region marker, commented-out code, divider or bare `#` line sits
    in the run but is not counted, and a blank, code, heredoc or docstring line ends it.
    """
    matches = comment_candidates(lines, path, keep_exempt=True)
    found = []
    index = 0

    while index < len(matches):
        if matches[index] is None:
            index += 1
            continue

        start = index
        count = 0
        kind = matches[index].group(1, 2)

        while (
            index < len(matches)
            and matches[index] is not None
            and matches[index].group(1, 2) == kind
        ):
            if counts_toward_block(matches[index]):
                count += 1

            index += 1

        if count > MAX_BLOCK_LINES:
            found.append((start, count))

    return found
