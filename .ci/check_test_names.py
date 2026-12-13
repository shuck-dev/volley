#!/usr/bin/env python3
"""Check that a test file under tests/unit or tests/node is named after the script it tests.
The name is test_<script>.gd or test_<script>.<concern>.gd, where <script> is the stem of a .gd file under scripts/."""

import re
import sys
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parent.parent
NAME = re.compile(r"^test_(?P<script>[a-z0-9_]+)(\.(?P<concern>[a-z0-9_]+))?\.gd$")
NAMED_AFTER_SCRIPT = (("tests", "unit"), ("tests", "node"))
EXEMPT = (("tests", "unit", "build"),)
SECTION = "tests/TESTING.md, Naming a test file"


def script_stems():
    return {path.stem for path in (ROOT / "scripts").rglob("*.gd")}


def is_named_after_script(path):
    parts = PurePosixPath(path).parts

    if not path.endswith(".gd"):
        return False

    if any(parts[: len(prefix)] == prefix for prefix in EXEMPT):
        return False

    return any(parts[: len(prefix)] == prefix for prefix in NAMED_AFTER_SCRIPT)


def problem_with(path, stems):
    name = PurePosixPath(path).name
    match = NAME.match(name)

    if match is None:
        return f"`{name}` is not test_<script>.gd or test_<script>.<concern>.gd"

    if match.group("script") not in stems:
        return f"`{match.group('script')}` is the stem of no script under scripts/"

    return None


def main(paths):
    failed = False
    stems = script_stems()

    for path in paths:
        if not is_named_after_script(path):
            continue

        problem = problem_with(path, stems)

        if problem is not None:
            failed = True
            print(f"{path}: test file is not named after a script, {problem}, see {SECTION}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
