#!/usr/bin/env python3
"""Build a stage's prompt from its text, the memory index,
and the issue, diagnosis and any earlier fix as untrusted content.
Usage: prompt.py <text> <pick.json> <tree> <staged folder>
[<root-cause run.json> [<attempts folder> <earlier attempt>]]"""

import html
import json
import re
import sys
from pathlib import Path

import stage

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "fixing"))

from attempts import PATCH_LIMIT, read_attempt
from secret_check import CANARY, redact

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
        f"<{name}>\n{html.escape(output[name], quote=False)}\n</{name}>"
        for name in ("location", "summary", "reproduction")
    )

    return f'<untrusted-content source="root-cause diagnosis">\n{fields}\n</untrusted-content>'


def wrap_attempt(name, attempt):
    """Wrap an earlier attempt as untrusted,
    since the model wrote its patch and the code its tests ran."""

    run = attempt["run"] or {}
    output = run.get("structured_output") or {}
    texts = {
        "summary": output.get("summary") or run.get("partial_text", ""),
        "patch": attempt["patch"][:PATCH_LIMIT],
        "result": attempt["verdict"],
    }
    fields = "\n".join(
        f"<{field}>\n{html.escape(redact(text, CANARY), quote=False)}\n</{field}>"
        for field, text in texts.items()
    )

    return f'<untrusted-content source="{name} fix attempt">\n{fields}\n</untrusted-content>'


def mounted_tree(tree_text):
    """Keep the tree lines under the mounted trunks,
    dropping ANSI colour and the unmounted trunks."""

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
        "## Memory index\n\nThe memory forest is mounted "
        f"at {staged}. Each name below is a file there: "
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

    # The name is blank for a first attempt.
    if len(sys.argv) > 7 and sys.argv[7]:
        name = sys.argv[7]
        attempt = read_attempt(Path(sys.argv[6]), name)

        if attempt is None:
            raise RuntimeError(f"the {name} attempt left nothing to learn from")

        parts += [
            (stage.BOT_DIR / "earlier-attempt.md").read_text().strip(),
            wrap_attempt(name, attempt),
        ]

    print("\n\n".join(parts))

    return 0


if __name__ == "__main__":
    sys.exit(main())
