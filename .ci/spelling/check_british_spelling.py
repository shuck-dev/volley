#!/usr/bin/env python3
"""Run codespell with the British dictionary over markdown prose,
with code, links, URLs and quotations masked out.
A proper name or title that keeps its American spelling goes in british_spelling_phrases.txt.
"""

import re
import subprocess
import sys
import tempfile
from pathlib import Path

DICTIONARY = Path(__file__).with_name("dictionary_en_gb.txt").resolve()
PHRASES = Path(__file__).with_name("british_spelling_phrases.txt").resolve()
OPENING_FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})")
CODE_SPAN = re.compile(r"(`+)(.+?)(?<!`)\1(?!`)", re.DOTALL)
LINK_TARGET = re.compile(r"\]\([^)\n]*\)|\]\[[^\]\n]*\]|^\s*\[[^\]\n]+\]:\s*\S+", re.MULTILINE)
URL = re.compile(r"<?https?://[^\s>)]+>?")
LIST_ITEM = re.compile(r"^\s*([-*+]|\d+[.)])\s")
INDENTED = re.compile(r"^( {4}|\t)")
QUOTATION = re.compile(r"\"[^\"\n]+\"|“[^”\n]+”")


def phrase_pattern(phrases_path):
    phrases = [line.strip() for line in phrases_path.read_text().splitlines()]
    phrases = [phrase for phrase in phrases if phrase and not phrase.startswith("#")]

    if not phrases:
        return None

    alternatives = (r"\s+".join(map(re.escape, phrase.split())) for phrase in phrases)

    return re.compile(r"\b(?:" + "|".join(alternatives) + r")\b")


PHRASE = phrase_pattern(PHRASES)


def blank_out(match):
    return re.sub(r"[^\n]", " ", match.group(0))


def mask_inline(paragraph):
    patterns = [CODE_SPAN, LINK_TARGET, URL, QUOTATION]

    if PHRASE is not None:
        patterns.append(PHRASE)

    for pattern in patterns:
        paragraph = pattern.sub(blank_out, paragraph)

    return paragraph


def closes_fence(line, fence):
    stripped = line.strip()

    return bool(stripped) and set(stripped) == {fence[0]} and len(stripped) >= len(fence)


def masked(text):
    result = []
    fence = None
    in_list = False
    previous_blank = True
    paragraph = []

    def flush():
        if paragraph:
            result.extend(mask_inline("\n".join(paragraph)).split("\n"))
            paragraph.clear()

    for line in text.split("\n"):
        if fence is not None:
            result.append("")

            if closes_fence(line, fence):
                fence = None

            continue

        opening = OPENING_FENCE.match(line)

        if opening:
            flush()
            fence = opening.group(1)
            result.append("")
            continue

        if not line.strip():
            flush()
            result.append(line)
            previous_blank = True
            continue

        if LIST_ITEM.match(line):
            in_list = True
        elif not line.startswith((" ", "\t")):
            in_list = False

        if INDENTED.match(line) and previous_blank and not in_list:
            flush()
            result.append("")
            continue

        previous_blank = False
        paragraph.append(line)

    flush()

    return "\n".join(result)


def relative_to_root(path, root):
    try:
        return Path(path).resolve().relative_to(root)
    except ValueError:
        sys.exit(f"check_british_spelling: {path} is outside the repository at {root}")


def main(paths):
    root = Path.cwd().resolve()
    configuration = root / ".codespellrc"
    relative_paths = [relative_to_root(path, root) for path in paths]

    with tempfile.TemporaryDirectory() as directory:
        for path in relative_paths:
            target = Path(directory) / path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(masked((root / path).read_text()))

        arguments = [
            "codespell",
            "-D",
            str(DICTIONARY),
            "--config",
            str(configuration),
            *map(str, relative_paths),
        ]
        result = subprocess.run(arguments, cwd=directory, check=False)

    return result.returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
