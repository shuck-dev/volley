"""Find game scripts whose classes, exports or public functions lack a docstring."""

import re

from comments.blocks import CLASS_ANNOTATION, CLASS_HEADER
from comments.scan import comment_start

GAME_SCRIPT = re.compile(r"^(\./)?scripts/.*\.gd$")
STRING = re.compile(r"\"(\\.|[^\"\\])*\"|'(\\.|[^'\\])*'")
# An annotation's arguments hold strings and one level of brackets.
# So a declaration on the same line never matches.
ARGUMENTS = r"(\((?:[^()\"']|" + STRING.pattern + r"|\([^()]*\))*\))?"
ANNOTATIONS = r"(@\w+" + ARGUMENTS + r"\s+)*?"
EXPORT = re.compile(r"^\s*" + ANNOTATIONS + r"@export(?!_(group|subgroup|category)\b)")
PUBLIC_FUNCTION = re.compile(r"^\s*" + ANNOTATIONS + r"(static\s+)?func\s+(?!_)\w+")
INNER_CLASS = re.compile(r"^\s*" + ANNOTATIONS + r"class\s+(?!_)\w+")
ANNOTATION_ONLY = re.compile(
    r"^\s*@(?!export_(group|subgroup|category)\b)\w+" + ARGUMENTS + r"\s*$"
)
LEADING_ANNOTATION = re.compile(CLASS_ANNOTATION.pattern + ARGUMENTS + r"\s*")
PLAIN_COMMENT = re.compile(r"#(?!#)")

NO_CLASS_DOC = (
    "class has no ## doc, say what it is in one sentence above "
    "class_name or below extends, with a blank line after"
)
NO_INNER_CLASS_DOC = (
    "inner class has no ## doc, say what it is in one sentence "
    "above it, or prefix _ if only this script uses it"
)
NO_EXPORT_DOC = "@export has no ## doc, say what it sets in one sentence on the line above"
NO_FUNCTION_DOC = (
    "public function has no ## doc, say what it does in one "
    "sentence above it, or prefix _ if only this script calls it"
)

DECLARATIONS = (
    (INNER_CLASS, NO_INNER_CLASS_DOC),
    (EXPORT, NO_EXPORT_DOC),
    (PUBLIC_FUNCTION, NO_FUNCTION_DOC),
)


def unclosed_parentheses(line):
    code = STRING.sub("", line)

    return code.count("(") - code.count(")")


def without_comment(line):
    column, _open_quote = comment_start(line, None)

    return line if column is None else line[:column].rstrip()


def join_wrapped_annotations(lines):
    """Lines as (first line index, text), with an annotation wrapped over several lines made one."""
    joined = []
    index = 0

    while index < len(lines):
        start = index
        text = lines[index]
        index += 1

        if text.lstrip().startswith("@"):
            text = without_comment(text)

            while unclosed_parentheses(text) > 0 and index < len(lines):
                text = f"{text} {without_comment(lines[index]).strip()}"
                index += 1

        joined.append((start, text))

    return joined


def is_class_line(line):
    """Whether a line is blank, a class annotation, or the extends or class_name line."""

    while annotation := LEADING_ANNOTATION.match(line):
        line = line[annotation.end() :]

    return line.strip() == "" or CLASS_HEADER.match(line) is not None


def is_comment_or_annotation(line):
    return PLAIN_COMMENT.match(line) is not None or ANNOTATION_ONLY.match(line) is not None


def has_class_doc(texts):
    index = 0

    while index < len(texts) and (
        is_class_line(texts[index]) or is_comment_or_annotation(texts[index])
    ):
        index += 1

    if index == len(texts) or not texts[index].startswith("##"):
        return False

    while index < len(texts) and (
        texts[index].startswith("##") or is_comment_or_annotation(texts[index])
    ):
        index += 1

    # A block that touches a member documents that member instead.
    return index == len(texts) or is_class_line(texts[index])


def has_doc_above(texts, index):
    above = index - 1

    while above >= 0 and ANNOTATION_ONLY.match(texts[above]):
        above -= 1

    return above >= 0 and texts[above].lstrip().startswith("##")


def find_missing_docstrings(lines, path):
    """Undocumented declarations in a game script as (line index, message)."""

    if not GAME_SCRIPT.match(path):
        return []

    joined = join_wrapped_annotations(lines)
    texts = [text for _start, text in joined]
    found = [] if has_class_doc(texts) else [(0, NO_CLASS_DOC)]

    for index, (start, text) in enumerate(joined):
        for declaration, message in DECLARATIONS:
            if declaration.match(text) and not has_doc_above(texts, index):
                found.append((start, message))

    return found
