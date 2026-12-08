#!/usr/bin/env python3
"""Run codespell with the British dictionary over markdown prose, with code spans and fenced blocks masked out."""

import re
import subprocess
import sys
import tempfile
from pathlib import Path

DICTIONARY = Path(__file__).with_name("dictionary_en_gb.txt").resolve()
CODE_SPAN = re.compile(r"`[^`]*`")
FENCE = re.compile(r"^\s*(```|~~~)")


def masked(text):
    lines = []
    in_fence = False

    for line in text.split("\n"):
        if FENCE.match(line):
            in_fence = not in_fence
            lines.append("")
        elif in_fence:
            lines.append("")
        else:
            lines.append(CODE_SPAN.sub("", line))

    return "\n".join(lines)


def main(paths):
    root = Path.cwd()
    configuration = root / ".codespellrc"

    with tempfile.TemporaryDirectory() as directory:
        for path in paths:
            target = Path(directory) / path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(masked(Path(path).read_text()))

        arguments = ["codespell", "-D", str(DICTIONARY), "--config", str(configuration), *paths]
        result = subprocess.run(arguments, cwd=directory, check=False)

    return result.returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
