#!/usr/bin/env python3
# Title Case a hyphen-separated name with a small-word filter.
# "title-is-this" -> "Title-is-This". "01-prototype" -> "01-Prototype".
import sys

SMALL = {
    "a",
    "an",
    "the",
    "and",
    "or",
    "but",
    "of",
    "in",
    "on",
    "to",
    "by",
    "at",
    "for",
    "with",
    "is",
    "as",
    "if",
    "vs",
    "from",
    "into",
}

parts = sys.argv[1].split("-")
out = []

for index, part in enumerate(parts):
    if not part:
        out.append(part)
        continue

    if index in (0, len(parts) - 1) or part.lower() not in SMALL:
        if part[0].isalpha() and part[0].islower():
            out.append(part[0].upper() + part[1:])
        else:
            out.append(part)
    else:
        out.append(part.lower())
print("-".join(out))
