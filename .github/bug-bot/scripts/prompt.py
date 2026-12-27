#!/usr/bin/env python3
"""Build a stage's prompt: the stage text, the memory index, then the issue and any diagnosis wrapped as untrusted content.
Usage: prompt.py <stage text> <pick.json> <memory tree> <staged folder> [<root-cause run.json>]"""

import html
import json
import re
import sys
from pathlib import Path

import stage

ANSI_ESCAPE = re.compile(r"\x1b\[[0-9;]*m")


def wrap_untrusted_issue(identifier, title, description):
    """Wrap the issue text so a closing tag inside it cannot end the wrapper."""

    return (
        f'<untrusted-content source="linear issue {html.escape(identifier, quote=True)}">\n'
        f"<title>{html.escape(title, quote=False)}</title>\n"
        f"<description>\n{html.escape(description, quote=False)}\n</description>\n"
        "</untrusted-content>"
    )


def wrap_diagnosis(output):
    """Wrap the diagnosis as untrusted too, since the issue text could have steered it."""

    fields = "\n".join(
        f"<{name}>\n{html.escape(output[name], quote=False)}\n</{name}>" for name in ("location", "summary", "reproduction")
    )

    return f'<untrusted-content source="root-cause diagnosis">\n{fields}\n</untrusted-content>'


def mounted_tree(tree_text):
    """Keep the tree lines under the mounted trunks, dropping ANSI colour and the unmounted trunks."""

    kept = []
    inside_mounted_trunk = False

    for line in ANSI_ESCAPE.sub("", tree_text).splitlines():
        if not line.startswith(" "):
            inside_mounted_trunk = line.strip() in stage.TRUNKS

        if inside_mounted_trunk:
            kept.append(line)

    return "\n".join(kept)


def trunk_summaries(staged):
    lines = []

    for trunk in stage.TRUNKS:
        fields, _ = stage.split_frontmatter((staged / f"{trunk}.md").read_text())
        lines.append(f"- {trunk}: {fields['description']}")

    return "\n".join(lines)


def memory_index(tree_text, staged):
    return (
        f"## Memory index\n\nThe memory forest is mounted at {staged}. Each name below is a file there: "
        f"a trunk is {staged}/<name>.md and a branch or leaf is {staged}/<trunk>/<name>.md. "
        "Open a node only when the work touches its subject.\n\n"
        f"{trunk_summaries(staged)}\n\n```\n{mounted_tree(tree_text)}\n```"
    )


def main():
    stage_text = Path(sys.argv[1]).read_text()
    pick = json.loads(Path(sys.argv[2]).read_text())
    tree_text = Path(sys.argv[3]).read_text()
    staged = Path(sys.argv[4]).resolve()
    parts = [
        stage_text.strip(),
        memory_index(tree_text, staged),
        wrap_untrusted_issue(pick["identifier"], pick["title"], pick["description"]),
    ]

    if len(sys.argv) > 5:
        parts.append(wrap_diagnosis(json.loads(Path(sys.argv[5]).read_text())["structured_output"]))

    print("\n\n".join(parts))

    return 0


if __name__ == "__main__":
    sys.exit(main())
