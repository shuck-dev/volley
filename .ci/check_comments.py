#!/usr/bin/env python3
"""Check comment prose in .gd, .py, .sh, .yml and shader files, covering sentence structure,
issue references, semicolons, colons, and the two-line cap on a comment block.
Every prose comment line ends a sentence, and an issue reference sits last
before the final full stop or right after `todo:`, which always carries one.
A script under `scripts/` carries a docstring on every class, export and function,
skipping inner classes and functions whose names start with `_`.
A GDScript file carries no section divider,
and a test file carries no header comment detached from the line below it.
"""

import sys

from comments.blocks import (
    find_long_comment_blocks,
    find_long_file_headers,
    find_section_dividers,
    find_test_headers,
)
from comments.docstrings import (
    find_multi_sentence_docstrings,
    find_multiline_var_docs,
    find_unmarked_docstring_names,
)
from comments.missing import find_missing_docstrings
from comments.references import (
    find_linear_ids,
    find_misplaced_issue_references,
    find_shouty_todos,
    find_unnumbered_todos,
)
from comments.sentences import (
    find_colons,
    find_long_multi_sentence,
    find_semicolons,
    find_split_sentences,
    find_unended_comments,
)


def main(arguments):
    failed = False

    for path in arguments:
        with open(path) as handle:
            lines = handle.read().split("\n")

        for index in find_split_sentences(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: comment line ends mid-sentence, "
                f"keep whole sentences per line: {lines[index].strip()}"
            )

        for index in find_unended_comments(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: comment line does not end with a "
                f"full stop, end the sentence: {lines[index].strip()}"
            )

        for index in find_misplaced_issue_references(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: issue reference goes last before the full "
                f"stop, after a comma, or right after todo: {lines[index].strip()}"
            )

        for index in find_unnumbered_todos(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: todo carries an issue number, "
                f"write todo: #N and what is left: {lines[index].strip()}"
            )

        for index in find_shouty_todos(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: todo is lowercase, write "
                f"todo: #N and what is left: {lines[index].strip()}"
            )

        for index in find_linear_ids(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: comment names a Linear id, cite "
                f"the GitHub issue as #N instead: {lines[index].strip()}"
            )

        for index in find_semicolons(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: comment uses a semicolon, "
                f"split it into sentences: {lines[index].strip()}"
            )

        for index in find_colons(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: comment uses a colon, say "
                f"it as a plain sentence: {lines[index].strip()}"
            )

        for index in find_long_multi_sentence(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: long comment holds several "
                f"sentences, give each its own line: {lines[index].strip()}"
            )

        for index in find_multiline_var_docs(lines, path):
            failed = True
            print(f"{path}:{index + 1}: a variable's docstring is one line: {lines[index].strip()}")

        for index in find_multi_sentence_docstrings(lines, path):
            failed = True
            print(f"{path}:{index + 1}: a docstring holds one sentence: {lines[index].strip()}")

        for index, problem in find_unmarked_docstring_names(lines, path):
            failed = True
            print(f"{path}:{index + 1}: {problem}: {lines[index].strip()}")

        for index, problem in find_missing_docstrings(lines, path):
            failed = True
            print(f"{path}:{index + 1}: {problem}: {lines[index].strip()}")

        for index in find_section_dividers(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: section divider, let the "
                f"names do the grouping: {lines[index].strip()}"
            )

        for index in find_test_headers(lines, path):
            failed = True
            print(
                f"{path}:{index + 1}: test header comment, attach a why to "
                f"the line it explains or drop it: {lines[index].strip()}"
            )

        header_starts = set()

        for start, count in find_long_file_headers(lines, path):
            failed = True
            header_starts.add(start)
            print(f"{path}:{start + 1}: file header runs to {count} lines, keep it to two")

        for start, count in find_long_comment_blocks(lines, path):
            if start not in header_starts:
                failed = True
                print(f"{path}:{start + 1}: comment block runs to {count} lines, keep it to two")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
