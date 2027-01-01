#!/usr/bin/env python3
"""Reject a GDScript export group that holds more
than five exports or that carries a catch-all name.
The ungrouped exports count as one group,
a subgroup or category starts a new one, and an inner class counts on its own."""

import re
import sys

LIMIT = 5
CATCH_ALL_NAMES = {"look", "looks", "appearance"}
EXPORT = re.compile(r"^(\s*)@export(?!_(?:group|subgroup|category|storage|tool_button)\b)\w*")
GROUP = re.compile(r"""^(\s*)@export_(?:group|subgroup|category)\(\s*(["'])(.*?)\2""")
SECTION = "BEST_PRACTICES.md, Tunables"


def indent_of(line):
    return len(line) - len(line.lstrip())


def violations_in(path):
    with open(path, encoding="utf-8") as handle:
        lines = handle.read().split("\n")

    states = {}

    def flush(indent):
        name, start, count = states.pop(indent)

        if count > LIMIT:
            label = f"group {name!r}" if name else "the ungrouped group"
            yield (
                start,
                (
                    f"{label} holds {count} exports, split it "
                    f"by part to at most {LIMIT}, see {SECTION}"
                ),
            )

    for number, line in enumerate(lines, 1):
        stripped = line.strip()

        if not stripped or stripped.startswith("#"):
            continue

        indent = indent_of(line)

        for deeper in sorted((key for key in states if key > indent), reverse=True):
            yield from flush(deeper)

        header = GROUP.match(line)

        if header:
            if indent in states:
                yield from flush(indent)

            name = header.group(3)
            states[indent] = (name, number, 0)

            if name.lower() in CATCH_ALL_NAMES:
                yield (
                    number,
                    (
                        f"group {name!r} is a catch-all, name the "
                        f"group after the part it shapes, see {SECTION}"
                    ),
                )

        elif EXPORT.match(line):
            name, start, count = states.get(indent, ("", number, 0))
            states[indent] = (name, start, count + 1)

    for indent in sorted(states, reverse=True):
        yield from flush(indent)


def main(paths):
    failed = False

    for path in paths:
        for number, message in violations_in(path):
            failed = True
            print(f"{path}:{number}: {message}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
