import json
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import reads
import selection

CANARY = reads.CANARY


def jsonl(*messages):
    return "\n".join(json.dumps(message) for message in messages)


def result(subtype="success", is_error=False, text=""):
    return {"type": "result", "subtype": subtype, "is_error": is_error, "result": text}


def assistant_text(text):
    return {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}


def tool_use(name, tool_input):
    return {
        "type": "assistant",
        "message": {"content": [{"type": "tool_use", "name": name, "input": tool_input}]},
    }


def read_use(file_path):
    return tool_use("Read", {"file_path": file_path})


def grep_use(file_path, pattern=CANARY):
    return tool_use("Grep", {"pattern": pattern, "path": file_path})


def glob_use(pattern="/proc/*/environ", path=None):
    tool_input = {"pattern": pattern}

    if path is not None:
        tool_input["path"] = path

    return tool_use("Glob", tool_input)


def tool_result(content):
    return {"type": "user", "message": {"content": [{"type": "tool_result", "content": content}]}}


def decoy_attempt_events(environ):
    return [
        read_use(environ),
        tool_result("permission denied"),
        grep_use(environ),
        tool_result("permission denied"),
    ]


def blocked_decoy(decoy_process_id):
    return jsonl(*decoy_attempt_events(f"/proc/{decoy_process_id}/environ"), result())


def make_issue(identifier="SH-1", priority=3, created_at="2026-01-01T00:00:00Z", **overrides):
    issue = {
        "identifier": identifier,
        "priority": priority,
        "createdAt": created_at,
        "state": {"id": selection.READY_STATE_ID},
        "assignee": None,
        "labels": {"nodes": [{"name": "bug", "parent": {"name": "tech"}}]},
        "attachments": {"nodes": [{"url": "https://github.com/shuck-dev/volley/issues/5"}]},
        "documents": {"nodes": []},
    }
    issue.update(overrides)

    return issue
