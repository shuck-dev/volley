#!/usr/bin/env python3
"""Stage the memory, skills and agents the bug bot may
read into a folder that becomes its working folder.
Usage: stage.py <volley-ai checkout> <staged folder> [<fix model>].
Nothing outside the lists below is copied."""

import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from stages import AGENTS_FILE, BOT_DIR, STAGES

SKILLS = (
    "commits",
    "pr",
    "code-style",
    "code-comments",
    "test",
    "godot-reference",
    "untrusted-content",
)
AGENTS = ("root-cause-analyst", "integration-scenario-author", "verifier")
# The relational and dispatcher branches assume an interactive session, so they stay unmounted.
TRUNKS = ("trunk_volley", "trunk_dev_cycle", "trunk_docs")
MEMORY_FILES = ("ai/godot-quirks.md",)
RUNNER_TOOLS = ("StructuredOutput", "Skill")
DISPATCHER_VOLLEY_AI_PATH = Path("/home") / "josh" / "gamedev" / "volley-ai"


def stage_tools():
    """Return the tools the stage definitions allow, gathered across every stage."""

    tools = []

    for stage in STAGES.values():
        for tool in [*stage["tools"].split(","), *stage.get("server_tools", ())]:
            name = tool.strip()

            if name and name not in tools:
                tools.append(name)

    return tools


def point_at_staged_copy(text, staged_dir):
    """Rewrite the dispatcher's local checkout path to the staged folder,
    so a path a skill names resolves."""

    return text.replace(f"{DISPATCHER_VOLLEY_AI_PATH}/", f"{staged_dir}/")


def split_frontmatter(text):
    """Return the frontmatter key and value pairs and the body of a markdown file."""

    _, header, body = text.split("---\n", 2)
    fields = {}

    for line in header.splitlines():
        key, separator, value = line.partition(":")

        if separator:
            fields[key.strip()] = value.strip().strip('"')

    return fields, body.strip()


def agent_definition(text, allowed_tools):
    """Build the --agents entry, keeping only the allowed
    tools and adding StructuredOutput for --json-schema."""

    fields, body = split_frontmatter(text)
    tools = [tool.strip() for tool in fields["tools"].split(",") if tool.strip() in allowed_tools]

    for tool in RUNNER_TOOLS:
        if tool not in tools:
            tools.append(tool)

    return {
        "description": fields["description"],
        "prompt": body,
        "tools": tools,
        "model": fields["model"],
    }


def copy_text_tree(source, destination, staged_dir):
    destination.mkdir(parents=True, exist_ok=True)

    for path in sorted(source.rglob("*")):
        target = destination / path.relative_to(source)

        if path.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        elif path.suffix == ".md":
            target.write_text(point_at_staged_copy(path.read_text(), staged_dir))
        else:
            shutil.copy(path, target)


def stage(ai_dir, staged_dir):
    for skill in SKILLS:
        copy_text_tree(
            ai_dir / "skills" / skill, staged_dir / ".claude" / "skills" / skill, staged_dir
        )

    for trunk in TRUNKS:
        shutil.copy(ai_dir / f"{trunk}.md", staged_dir / f"{trunk}.md")
        copy_text_tree(ai_dir / trunk, staged_dir / trunk, staged_dir)

    for memory_file in MEMORY_FILES:
        (staged_dir / memory_file).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(ai_dir / memory_file, staged_dir / memory_file)

    agents = {}
    allowed_tools = stage_tools()

    for name in AGENTS:
        text = point_at_staged_copy(
            (ai_dir / "agents" / "claude" / f"{name}.md").read_text(), staged_dir
        )
        agents[name] = agent_definition(text, allowed_tools)

    for path in sorted((BOT_DIR / "agents").glob("*.md")):
        agents[path.stem] = agent_definition(path.read_text(), allowed_tools)

    return agents


def main():
    ai_dir = Path(sys.argv[1]).resolve()
    staged_dir = Path(sys.argv[2]).resolve()
    staged_dir.mkdir(parents=True, exist_ok=True)
    agents = stage(ai_dir, staged_dir)

    if len(sys.argv) > 3:
        agents[STAGES["fix"]["agent"]]["model"] = sys.argv[3]

    (staged_dir / AGENTS_FILE).write_text(json.dumps(agents))
    print(
        f"Staged {len(SKILLS)} skills, {len(TRUNKS)} trunks "
        f"and {len(agents)} agents into {staged_dir}."
    )

    return 0


if __name__ == "__main__":
    sys.exit(main())
