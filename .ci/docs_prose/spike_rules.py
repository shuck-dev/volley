"""Check that a spike file is named by date and holds its sections in order."""

import re

from docs_prose.markdown import next_fence

SPIKES_ROOT = "docs/spikes/"
SPIKE_NAME = re.compile(r"^(\d{4}-\d{2}-\d{2})-[a-z0-9]+(-[a-z0-9]+)*\.md$")
SECTION_RULE_FROM = "2026-12-07"
REQUIRED_SECTIONS = ["TL;DR", "Problem", "Answer", "Why"]
OPTIONAL_SECTIONS = ["Alternatives", "Open Questions", "Terms"]


def check_name(path):
    if not path.startswith(SPIKES_ROOT) or path == SPIKES_ROOT + "INDEX.md":
        return []

    if SPIKE_NAME.match(path[len(SPIKES_ROOT) :]):
        return []

    return [("block", 1, "spike-name", "spike file is not named YYYY-MM-DD-<kebab-name>.md")]


def spike_date(path):
    match = SPIKE_NAME.match(path[len(SPIKES_ROOT) :]) if path.startswith(SPIKES_ROOT) else None

    return match.group(1) if match else None


def check_sections(path, lines):
    date = spike_date(path)

    if date is None or date < SECTION_RULE_FROM:
        return []

    open_fence = None
    sections = []

    for number, line in enumerate(lines, start=1):
        was_fenced = open_fence is not None
        open_fence = next_fence(line, open_fence)

        if not was_fenced and open_fence is None and line.startswith("## "):
            sections.append((number, line[3:].strip()))

    names = [name for _, name in sections]
    expected = (
        "## "
        + ", ## ".join(REQUIRED_SECTIONS)
        + (
            ", then optional ## Alternatives, then optional "
            "## Open Questions, then optional ## Terms last"
        )
    )

    for index, wanted_name in enumerate(REQUIRED_SECTIONS):
        if index >= len(names):
            return [
                (
                    "block",
                    sections[-1][0] if sections else 1,
                    "spike-sections",
                    f"missing ## {wanted_name}, expected {expected}",
                )
            ]

        if names[index] != wanted_name:
            return [
                (
                    "block",
                    sections[index][0],
                    "spike-sections",
                    f"found ## {names[index]} where ## {wanted_name} belongs, expected {expected}",
                )
            ]

    position = 0

    for offset, name in enumerate(names[len(REQUIRED_SECTIONS) :]):
        if name not in OPTIONAL_SECTIONS or OPTIONAL_SECTIONS.index(name) < position:
            return [
                (
                    "block",
                    sections[len(REQUIRED_SECTIONS) + offset][0],
                    "spike-sections",
                    f"## {name} is extra or out of order, expected {expected}",
                )
            ]

        position = OPTIONAL_SECTIONS.index(name) + 1

    return []
