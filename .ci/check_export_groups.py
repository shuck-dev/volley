#!/usr/bin/env python3
"""Reject a GDScript export group that holds more than five exports or that carries a catch-all name.
The exports before the first group count as one group, and a subgroup starts a new one."""

import re
import sys

LIMIT = 5
CATCH_ALL_NAMES = {"look", "looks", "appearance"}
EXPORT = re.compile(r"^@export(?!_(?:group|subgroup|category)\b)\w*")
GROUP = re.compile(r'^@export_(?:group|subgroup|category)\(\s*"([^"]*)"')
SECTION = "BEST_PRACTICES.md, Tunables"


def violations_in(path):
    with open(path, encoding="utf-8") as handle:
        lines = handle.read().split("\n")

    name = None
    start = 1
    count = 0

    for number, line in enumerate(lines + ['@export_group("")'], 1):
        header = GROUP.match(line)

        if not header and not EXPORT.match(line):
            continue

        if not header:
            start = number if name is None and count == 0 else start
            count += 1
            continue

        if count > LIMIT:
            label = "the exports before the first group" if name is None else f"group {name!r}"
            yield start, f"{label} holds {count} exports, split it by part to at most {LIMIT}, see {SECTION}"

        name = header.group(1)
        start = number
        count = 0

        if name.lower() in CATCH_ALL_NAMES:
            yield number, (
                f"group {name!r} is a catch-all, name the group after the part it shapes, see {SECTION}"
            )


def main(paths):
    failed = False

    for path in paths:
        for number, message in violations_in(path):
            failed = True
            print(f"{path}:{number}: {message}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
