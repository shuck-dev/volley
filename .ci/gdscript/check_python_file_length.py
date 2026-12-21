#!/usr/bin/env python3
"""Reject a tracked Python file longer than the line cap gdlintrc sets for GDScript.
A file in OVER_CAP carries its current length, so a change in length fails until the number is updated."""

import re
import subprocess
import sys
from pathlib import Path

REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
EXCLUDED_PREFIX = "addons/"
SECTION = "CODE_STYLE.md, Python"
LIST_LOCATION = ".ci/gdscript/check_python_file_length.py"
# Adding a file or raising a number is for the reviewer to refuse.
OVER_CAP = {
    ".ci/check_comments.py": 621,
    ".ci/check_docs_prose.py": 494,
    ".ci/gdscript/check_gd_spacing.py": 599,
    ".ci/tests/test_bug_bot.py": 516,
    ".github/scripts/check_versions.py": 691,
}


def read_line_cap(gdlintrc_text):
    """Return the max-file-lines value from the text of a gdlintrc."""
    match = re.search(r"^max-file-lines:\s*(\d+)\s*$", gdlintrc_text, re.MULTILINE)

    if match is None:
        raise ValueError("gdlintrc sets no max-file-lines")

    return int(match.group(1))


def line_count(text):
    """Return the number of lines in the text."""

    return len(text.splitlines())


def violations(line_counts, cap, ceilings):
    """Return one message for each file over its limit, listed too long or listed needlessly."""
    messages = []

    for path, count in sorted(line_counts.items()):
        if path in ceilings:
            messages.extend(listed_file_messages(path, count, cap, ceilings[path]))
        elif count > cap:
            messages.append(f"{path}: {count} lines, over the {cap} line cap, see {SECTION}")

    for path in sorted(set(ceilings) - set(line_counts)):
        messages.append(f"{path}: listed in {LIST_LOCATION} but not tracked, remove it from the list")

    return messages


def listed_file_messages(path, count, cap, ceiling):
    """Return the messages for a file in OVER_CAP whose length is not its ceiling, or is not over the cap."""

    if count <= cap:
        return [f"{path}: {count} lines, at or under the {cap} line cap, remove it from the list in {LIST_LOCATION}"]

    if count > ceiling:
        return [f"{path}: {count} lines, over its ceiling of {ceiling}, a listed file may not grow"]

    if count < ceiling:
        return [f"{path}: {count} lines, under its ceiling of {ceiling}, lower its ceiling to {count}"]

    return []


def tracked_python_files():
    """Return every tracked Python file outside the excluded folders."""
    result = subprocess.run(
        ["git", "ls-files", "-z", "*.py"],
        capture_output=True,
        text=True,
        check=True,
        cwd=REPOSITORY_ROOT,
    )
    paths = [path for path in result.stdout.split("\0") if path]

    return [path for path in paths if not path.startswith(EXCLUDED_PREFIX)]


def main():
    """Check every tracked Python file and return 1 when any breaks the cap."""
    cap = read_line_cap((REPOSITORY_ROOT / "gdlintrc").read_text())
    line_counts = {}

    for path in tracked_python_files():
        file = REPOSITORY_ROOT / path

        if file.is_file():
            line_counts[path] = line_count(file.read_text())

    messages = violations(line_counts, cap, OVER_CAP)

    for message in messages:
        print(message)

    return 1 if messages else 0


if __name__ == "__main__":
    sys.exit(main())
