#!/usr/bin/env python3
"""Check that no sentence runs across a comment line break.

Covers .gd, .py, .sh and .yml/.yaml files.
Of two adjacent full-line comments with the same marker and indent, the first must end a sentence.
The marker is # in every language, and ## also in .gd.
A sentence ends with a full stop, ! or ?, optionally then a closing bracket, quote or backtick.
These are not sentences and pass: list items, headings and dividers, @tag lines, bare markers.
Code commented out with no space after the marker (#x = 1) also passes.
So do shebang lines and tool directives (shellcheck, noqa, type:, and the like).
A trailing comment after code is not a full-line comment, so a "# v7" trailer is never checked.

Lines inside a Python triple-quoted string are text, not comments, and are skipped.
So are lines inside a shell heredoc: a << TAG on a non-comment line whose terminator appears later.
A string that spans lines in any other form is not recognised.

Usage: check_comments.py FILE...
Exit 1 when any comment ends mid-sentence.
"""

import re
import sys

SENTENCE_END = re.compile(r"[.!?][)\]}\"'`]*$")
NOT_PROSE = re.compile(r"^\s*([-*+]\s|\d+[.)]\s|@|[^\w\s]*$|[-=#_*~]{3})")
DIRECTIVE = re.compile(r"^\s*(shellcheck|noqa|type:|pylint:|mypy:|pyright:|ruff:|yamllint|nosec|pragma)\b")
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


def main(arguments):
    failed = False

    for path in arguments:
        with open(path) as handle:
            lines = handle.read().split("\n")

        for index in find_split_sentences(lines, path):
            failed = True
            print(f"{path}:{index + 1}: comment line ends mid-sentence, keep whole sentences per line: {lines[index].strip()}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
