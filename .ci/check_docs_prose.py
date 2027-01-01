#!/usr/bin/env python3
"""Check docs prose: spike names and sections, meta-commentary, effect-hiding verbs, and style warnings.
Blocking rules exit non-zero, WARN rules print and exit zero. Modes: files (whole), --staged, --base REF, --self-test.
"""

import sys

from docs_prose.changed_lines import git_output, parse_changed_lines
from docs_prose.file_checks import check_file, in_scope
from docs_prose.self_test import self_test

# Copy detection finds a moved file even when a new page has taken its old path.
DOCS_DIFF = ["diff", "-U0", "--no-color", "--no-ext-diff", "--find-copies"]


def run(paths, changed_by_path):
    blocked = False

    for path in paths:
        if not in_scope(path):
            continue

        try:
            with open(path, encoding="utf-8") as handle:
                lines = handle.read().splitlines()
        except FileNotFoundError:
            continue

        for severity, line, rule, detail in check_file(
            path, lines, changed_by_path.get(path, set()) if changed_by_path is not None else None
        ):
            if severity == "block":
                blocked = True
                print(f"{path}:{line}: {rule}: {detail}")
            else:
                print(f"WARN {path}:{line}: {rule}: {detail}")

    return 1 if blocked else 0


def main(arguments):
    if arguments[:1] == ["--self-test"]:
        return self_test(main)

    if arguments[:1] == ["--staged"]:
        paths = arguments[1:]

        return run(paths, parse_changed_lines(git_output([*DOCS_DIFF, "--cached", "--", "docs"])))

    if arguments[:1] == ["--base"] and len(arguments) == 2:
        names = git_output(
            [
                "diff",
                "-z",
                "--name-only",
                "--diff-filter=ACMR",
                f"{arguments[1]}..HEAD",
                "--",
                "docs",
            ]
        )
        diff = git_output([*DOCS_DIFF, f"{arguments[1]}..HEAD", "--", "docs"])

        return run([name for name in names.split("\0") if name], parse_changed_lines(diff))

    return run(arguments, None)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
