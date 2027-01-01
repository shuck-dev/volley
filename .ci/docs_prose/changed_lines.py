"""Read which lines a git diff added, so a rule can judge only what changed."""

import re
import subprocess


def parse_changed_lines(diff_text):
    """Map each path in a zero-context diff to the set of added line numbers."""
    changed = {}
    path = None
    in_header = False

    for line in diff_text.splitlines():
        if line.startswith("diff --git "):
            in_header = True
            path = None
        elif in_header and line.startswith("+++ "):
            path = line[6:].split("\t")[0] if line.startswith("+++ b/") else None
            in_header = False

            if path is not None:
                changed.setdefault(path, set())
        elif line.startswith("@@") and path is not None:
            in_header = False
            match = re.match(r"@@ -\S+ \+(\d+)(?:,(\d+))? @@", line)
            count = int(match.group(2)) if match.group(2) is not None else 1
            changed[path].update(range(int(match.group(1)), int(match.group(1)) + count))
        elif line.startswith("@@"):
            in_header = False

    return changed


def git_output(arguments):
    return subprocess.run(
        ["git", "-c", "core.quotepath=false", *arguments],
        capture_output=True,
        text=True,
        check=True,
    ).stdout
