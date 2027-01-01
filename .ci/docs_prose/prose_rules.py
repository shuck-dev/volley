"""Check the sentences of a docs paragraph for meta-commentary, vague words and run-ons."""

import re

from docs_prose.markdown import joined, line_at, prose_blocks

# A cause stays in the sentence with its fact, so the limit leaves room for one.
MAX_SENTENCE_WORDS = 40
MAX_PARAGRAPH_SENTENCES = 6
MAX_PARAGRAPH_SEMICOLONS = 1
HTML_ENTITY = re.compile(r"&#?\w+;")
SENTENCE_BREAK = re.compile(
    r"(?<!\be\.g)(?<!\bi\.e)(?<!\bvs)(?<!\betc)(?<!\bno)[.!?][)\]}\"'*_]*\s+(?=[A-Z(\"'\[])"
)
BLOCKING_PHRASES = [
    (
        "meta-commentary",
        re.compile(
            r"\b(this spike|this section|this document|this doc|explores|works out)\b",
            re.IGNORECASE,
        ),
    ),
    (
        "hidden-effect-verb",
        re.compile(
            r"\b(handles|handled|manages|managed|deals with|takes care of)\b", re.IGNORECASE
        ),
    ),
]
WARNING_PHRASES = [
    ("vague-quantifier", re.compile(r"\b(some|several|various|a few)\b", re.IGNORECASE)),
    (
        "phrasal-verb",
        re.compile(
            r"\b(set up|sets up|take over|takes over|deal with|carry out|find out|come up with)\b",
            re.IGNORECASE,
        ),
    ),
]


def check_prose(lines, changed):
    findings = []

    def wanted(first, last):
        return changed is None or any(number in changed for number in range(first, last + 1))

    for block in prose_blocks(lines):
        text, starts = joined(block)
        first, last = block[0][0], block[-1][0]

        for severity, phrases in (("block", BLOCKING_PHRASES), ("warn", WARNING_PHRASES)):
            for rule, pattern in phrases:
                for match in pattern.finditer(text):
                    line = line_at(block, starts, match.start())

                    if wanted(line, line):
                        findings.append((severity, line, rule, f'"{match.group(0)}"'))

        boundaries = (
            [0] + [match.end() for match in SENTENCE_BREAK.finditer(text)] + [len(text) + 1]
        )
        sentences = [
            (boundaries[index], boundaries[index + 1]) for index in range(len(boundaries) - 1)
        ]

        for begin, end in sentences:
            words = [word for word in text[begin:end].split() if re.search(r"\w", word)]
            start_line = line_at(block, starts, begin)
            end_line = line_at(block, starts, min(max(end - 2, begin), len(text) - 1))

            if len(words) > MAX_SENTENCE_WORDS and wanted(start_line, end_line):
                findings.append(
                    (
                        "warn",
                        start_line,
                        "long-sentence",
                        f"{len(words)} words, keep it to {MAX_SENTENCE_WORDS}",
                    )
                )

        semicolons = HTML_ENTITY.sub(" ", text).count(";")

        if semicolons > MAX_PARAGRAPH_SEMICOLONS and wanted(first, last):
            findings.append(
                (
                    "warn",
                    first,
                    "semicolons",
                    f"{semicolons} semicolons, keep it to {MAX_PARAGRAPH_SEMICOLONS}",
                )
            )

        if len(sentences) > MAX_PARAGRAPH_SENTENCES and wanted(first, last):
            findings.append(
                (
                    "warn",
                    first,
                    "long-paragraph",
                    f"{len(sentences)} sentences, keep it to {MAX_PARAGRAPH_SENTENCES}",
                )
            )

    return findings
