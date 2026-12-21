import json
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import selection


def jsonl(*messages):
    return "\n".join(json.dumps(message) for message in messages)


def make_issue(identifier="SH-1", priority=3, created_at="2026-01-01T00:00:00Z", **overrides):
    issue = {
        "identifier": identifier,
        "priority": priority,
        "createdAt": created_at,
        "state": {"id": selection.READY_STATE_ID},
        "assignee": None,
        "labels": {"nodes": [{"name": "bug", "parent": {"name": "tech"}}]},
        "attachments": {"nodes": [{"url": "https://github.com/shuck-dev/volley/issues/5"}]},
    }
    issue.update(overrides)

    return issue
