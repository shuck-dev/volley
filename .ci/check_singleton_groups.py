#!/usr/bin/env python3
"""Reject get_first_node_in_group calls in GDScript, the lookup that makes a group a singleton.
A group holds a set code acts on together, so a lone node is reached through a direct reference."""

import re
import sys

LOOKUP = re.compile(r"\bget_first_node_in_group\s*\(")
SECTION = "BEST_PRACTICES.md, No singleton groups"


def code_of(line):
    quote = None

    for index, character in enumerate(line):
        if quote:
            if character == quote and line[index - 1] != "\\":
                quote = None
        elif character in "\"'":
            quote = character
        elif character == "#":
            return line[:index]

    return line


def violations_in(path):
    with open(path, encoding="utf-8") as handle:
        for number, line in enumerate(handle, start=1):
            if LOOKUP.search(code_of(line)):
                yield number


def main(paths):
    failed = False

    for path in paths:
        for number in violations_in(path):
            failed = True
            print(
                f"{path}:{number}: `get_first_node_in_group` finds a node through a singleton group, "
                f"use a direct reference instead, see {SECTION}"
            )

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
