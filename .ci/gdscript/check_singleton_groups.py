#!/usr/bin/env python3
"""Reject get_first_node_in_group calls in GDScript, the lookup that makes a group a singleton.
A group holds a set code acts on together, so a lone node is reached through a direct reference."""

import re
import sys

LOOKUP = re.compile(r"\bget_first_node_in_group\s*\(")
SECTION = "BEST_PRACTICES.md, No singleton groups"


def code_of(text):
    """The text with comments and string contents blanked, newlines kept so line numbers hold."""
    masked = []
    closer = None
    index = 0

    while index < len(text):
        character = text[index]

        if closer is None:
            if character == "#":
                closer = "\n"
            elif character in "\"'":
                closer = character * 3 if text.startswith(character * 3, index) else character
                masked.append(" " * len(closer))
                index += len(closer)
                continue

            masked.append(" " if closer else character)
            index += 1
        elif character == "\\" and closer != "\n":
            masked.append("  ")
            index += 2
        elif text.startswith(closer, index) and closer != "\n":
            masked.append(" " * len(closer))
            index += len(closer)
            closer = None
        elif character == "\n":
            masked.append("\n")
            index += 1

            if len(closer) == 1:
                closer = None
        else:
            masked.append(" ")
            index += 1

    return "".join(masked)


def violations_in(path):
    with open(path, encoding="utf-8") as handle:
        code = code_of(handle.read())

    for match in LOOKUP.finditer(code):
        yield code.count("\n", 0, match.start()) + 1


def main(paths):
    failed = False

    for path in paths:
        for number in violations_in(path):
            failed = True
            print(
                f"{path}:{number}: `get_first_node_in_group` "
                "finds a node through a singleton group, "
                f"use a direct reference instead, see {SECTION}"
            )

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
