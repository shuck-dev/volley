#!/usr/bin/env python3
"""Check comment prose in .gd, .py, .sh and .yml files: no mid-sentence line breaks, no semicolons, one sentence per line past 100 characters.
Of two adjacent full-line comments with the same marker and indent, the first must end a sentence.
In .gd files a variable's ## docstring is one line, a ## docstring line holds one sentence,
and a file header is two lines, or three with a justified: note.
"""

import re
import sys

SENTENCE_END = re.compile(r"[.!?][)\]}\"'`]*$")
NOT_PROSE = re.compile(r"^\s*([-*+]\s|\d+[.)]\s|@|[^\w\s]*$|[-=#_*~]{3})")
DIRECTIVE = re.compile(r"^\s*(shellcheck|noqa|type:|pylint:|mypy:|pyright:|ruff:|yamllint|nosec|pragma)\b")
CODE_SPAN = re.compile(r"`[^`]*`")
SENTENCE_BREAK = re.compile(r"(?<!\be\.g)(?<!\bi\.e)(?<!\bvs)(?<!\betc)[.!?]\s+(?=[A-Z(\"'])")
LONG_LINE = 100
VAR_DECLARATION = re.compile(r"^\s*(@\w+(\([^)]*\))?\s+)*(static\s+)?var\s")
DOC_LINE = re.compile(r"^\s*##")
CLASS_HEADER = re.compile(r"^\s*(extends|class_name)\b")
JUSTIFIED = "justified:"
HEREDOC_START = re.compile(r"(?<!<)<<-?\s*[\"']?(\w+)[\"']?")


def comment_pattern(path):
    if path.endswith(".gd"):
        return re.compile(r"^(\s*)(##|#)(.*)$")

    return re.compile(r"^(\s*)(#)(.*)$")


def comment_prose(line, pattern):
    match = pattern.match(line)

    if match is None or not match.group(3).startswith(" "):
        return None

    if NOT_PROSE.match(match.group(3)) or DIRECTIVE.match(match.group(3)):
        return None

    return match


def comment_candidates(lines, path):
    pattern = comment_pattern(path)
    candidates = []
    in_triple_quote = False
    heredoc_end = None

    for index, line in enumerate(lines):
        if heredoc_end is not None:
            if line.strip() == heredoc_end:
                heredoc_end = None

            candidates.append(None)
            continue

        if path.endswith(".py") and line.count('"""') % 2 == 1:
            in_triple_quote = not in_triple_quote
            candidates.append(None)
            continue

        if in_triple_quote:
            candidates.append(None)
            continue

        started = HEREDOC_START.search(line)

        if started is not None and not line.lstrip().startswith("#") and not path.endswith((".gd", ".py")):
            if any(later.strip() == started.group(1) for later in lines[index + 1 :]):
                heredoc_end = started.group(1)

        candidates.append(comment_prose(line, pattern))

    return candidates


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


def find_semicolons(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is not None and ";" in CODE_SPAN.sub("", candidate.group(3)):
            found.append(index)

    return found


def find_long_multi_sentence(lines, path):
    found = []

    for index, candidate in enumerate(comment_candidates(lines, path)):
        if candidate is None or len(lines[index].rstrip()) <= LONG_LINE:
            continue

        if SENTENCE_BREAK.search(CODE_SPAN.sub("Code", candidate.group(3))):
            found.append(index)

    return found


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

        break

    if index >= len(lines) or not lines[index].lstrip().startswith("##"):
        return found

    start = index

    while index < len(lines) and lines[index].lstrip().startswith("##"):
        index += 1

    count = index - start
    followed_by_blank = index >= len(lines) or lines[index].strip() == ""

    if seen_class_header and not followed_by_blank:
        return found

    if count <= 2:
        return found

    if count == 3 and any(JUSTIFIED in lines[i].lower() for i in range(start, index)):
        return found

    found.append((start, count))

    return found


def main(arguments):
    failed = False

    for path in arguments:
        with open(path) as handle:
            lines = handle.read().split("\n")

        for index in find_split_sentences(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment line ends mid-sentence, keep whole sentences per line: {lines[index].strip()}")

        for index in find_semicolons(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment uses a semicolon, split it into sentences: {lines[index].strip()}")

        for index in find_long_multi_sentence(lines, path):
            failed = True
            print(f"{path}:{index + 1}: long comment holds several sentences, give each its own line: {lines[index].strip()}")

        for index in find_multiline_var_docs(lines, path):
            failed = True
            print(f"{path}:{index + 1}: a variable's docstring is one line: {lines[index].strip()}")

        for index in find_multi_sentence_docstrings(lines, path):
            failed = True
            print(f"{path}:{index + 1}: a docstring holds one sentence: {lines[index].strip()}")

        for start, count in find_long_file_headers(lines, path):
            failed = True
            print(f"{path}:{start + 1}: file header runs to {count} lines, keep it to two or justify a third with `justified:`")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
