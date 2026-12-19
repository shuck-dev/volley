#!/usr/bin/env python3
"""Stage the skills, agents and engine quirks note the bug bot is allowed to read into one folder for --add-dir.

Usage: stage.py <volley-ai checkout> <output folder>
Nothing outside the lists below is copied, so the rest of volley-ai stays out of the model's reach.
"""

import json
import shutil
import sys
from pathlib import Path

from stages import AGENTS_FILE

SKILLS = ("commits", "pr", "code-style", "code-comments", "test", "godot-reference", "untrusted-content")
AGENTS = ("root-cause-analyst", "integration-scenario-author", "verifier")
QUIRKS_FILE = "ai/godot-quirks.md"
RUNNER_TOOLS = ("StructuredOutput", "Skill")
JOSH_CHECKOUT = "/home/josh/gamedev/volley-ai/"


def point_at_staged_copy(text, output):
    """Rewrite the dispatcher's local checkout path to the staged folder, so a path a skill names resolves."""

    return text.replace(JOSH_CHECKOUT, f"{output}/")


def split_frontmatter(text):
    """Return the frontmatter key and value pairs and the body of a markdown file."""

    _, header, body = text.split("---\n", 2)
    fields = {}

    for line in header.splitlines():
        key, separator, value = line.partition(":")

        if separator:
            fields[key.strip()] = value.strip().strip('"')

    return fields, body.strip()


def agent_definition(text):
    """Build the --agents entry, adding the tools an agent file leaves out.

    StructuredOutput is how --json-schema delivers the final answer, so an agent without it ends in prose.
    """

    fields, body = split_frontmatter(text)

    return {
        "description": fields["description"],
        "prompt": body,
        "tools": [*(tool.strip() for tool in fields["tools"].split(",")), *RUNNER_TOOLS],
        "model": fields["model"],
    }


def copy_text_tree(source, destination, output):
    destination.mkdir(parents=True, exist_ok=True)

    for path in sorted(source.rglob("*")):
        target = destination / path.relative_to(source)

        if path.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        elif path.suffix == ".md":
            target.write_text(point_at_staged_copy(path.read_text(), output))
        else:
            shutil.copy(path, target)


def stage(ai_dir, output):
    for skill in SKILLS:
        copy_text_tree(ai_dir / "skills" / skill, output / ".claude" / "skills" / skill, output)

    (output / QUIRKS_FILE).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(ai_dir / QUIRKS_FILE, output / QUIRKS_FILE)

    agents = {}

    for name in AGENTS:
        text = point_at_staged_copy((ai_dir / "agents" / "claude" / f"{name}.md").read_text(), output)
        agents[name] = agent_definition(text)

    (output / AGENTS_FILE).write_text(json.dumps(agents))


def main():
    ai_dir = Path(sys.argv[1]).resolve()
    output = Path(sys.argv[2]).resolve()
    output.mkdir(parents=True, exist_ok=True)
    stage(ai_dir, output)
    print(f"Staged {len(SKILLS)} skills and {len(AGENTS)} agents into {output}.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
