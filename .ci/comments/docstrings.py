"""Check the shape of GDScript docstrings and the names they mark up."""

import re

from comments.scan import (
    CODE_SPAN,
    DIRECTIVE,
    DOC_LINE,
    NOT_PROSE,
    comment_candidates,
    comment_pattern,
)
from comments.sentences import BBCODE_SPAN, SENTENCE_BREAK, URL

BBCODE_TAG = re.compile(r"\[[^\]]*\]")
SNAKE_CASE_NAME = re.compile(r"(?<!\w)_?[A-Za-z0-9]+(?:_[A-Za-z0-9]+)+(?![\w])")
CODE_FILE_NAME = re.compile(
    r"(?<![\w.])[\w/-]*\w\.(?:gd|tscn|tres|gdshaderinc|gdshader|png|svg|json|cfg)\b"
)
DOC_TAG = re.compile(r"^\s@(?:tutorial(?:\([^)]*\))?|deprecated|experimental):?\s*")
VAR_DECLARATION = re.compile(r"^\s*(@\w+(\([^)]*\))?\s+)*(static\s+)?var\s")


def find_multi_sentence_docstrings(lines, path):
    found = []

    if not path.endswith(".gd"):
        return found

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is None or candidate.group(2) != "##":
            continue

        if SENTENCE_BREAK.search(CODE_SPAN.sub("Code", candidate.group(3))):
            found.append(index)

    return found


def unmarked_name_problem(text):
    """What a docstring line's text leaves unmarked,
    as a short message, or None when every code name sits in BBCode."""

    if "`" in text:
        return (
            "docstring is BBCode, drop the backticks and "
            "wrap the name in [code] or a cross-reference tag"
        )

    prose = BBCODE_TAG.sub("", BBCODE_SPAN.sub("", URL.sub("", text)))

    if CODE_FILE_NAME.search(prose):
        return "docstring names a file bare, wrap it in [code]"

    if SNAKE_CASE_NAME.search(prose):
        return (
            "docstring names a code identifier bare, wrap it in [code] "
            "or a cross-reference tag such as [member x] or [method x]"
        )

    return None


def docstring_prose(line, pattern):
    """A docstring line's prose after any leading doc tag,
    or None when it is not a docstring line."""
    match = pattern.match(line)

    if match is None or match.group(2) != "##" or not match.group(3).startswith(" "):
        return None

    text = match.group(3)
    tag = DOC_TAG.match(text)

    if tag is not None:
        return text[tag.end() :]

    if NOT_PROSE.match(text) or DIRECTIVE.match(text):
        return None

    return text


def find_unmarked_docstring_names(lines, path):
    """Docstring lines in a .gd file as (line index,
    message) where a code name sits outside BBCode."""
    found = []

    if not path.endswith(".gd"):
        return found

    pattern = comment_pattern(path)

    for index, line in enumerate(lines):
        text = docstring_prose(line, pattern)

        if text is None:
            continue

        problem = unmarked_name_problem(text)

        if problem is not None:
            found.append((index, problem))

    return found


def find_multiline_var_docs(lines, path):
    found = []

    if not path.endswith(".gd"):
        return found

    for index, line in enumerate(lines):
        if not VAR_DECLARATION.match(line):
            continue

        if index >= 2 and DOC_LINE.match(lines[index - 1]) and DOC_LINE.match(lines[index - 2]):
            found.append(index)

    return found
