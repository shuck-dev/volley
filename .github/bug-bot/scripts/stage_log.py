"""Describe a stage's tool calls for the public log, leaving out the model's words and any file contents."""

import json

from secret_check import CANARY, redact

# The inputs that say what a tool looked at. Any other tool shows its name alone.
LOGGED_INPUTS = {
    "Read": ("file_path",),
    "Edit": ("file_path",),
    "Write": ("file_path",),
    "Grep": ("pattern", "path"),
    "Glob": ("pattern", "path"),
    "Skill": ("skill",),
}
MAX_CALL_LENGTH = 200


def tool_calls(line):
    """Return the tool calls in one line of the stream."""

    try:
        message = json.loads(line)
    except json.JSONDecodeError:
        return []

    if message.get("type") != "assistant":
        return []

    return [block for block in message["message"]["content"] if block.get("type") == "tool_use"]


def describe_call(call, workspace):
    """Return a tool call as one redacted line, with paths inside the workspace shortened."""

    inputs = call.get("input") or {}
    details = [
        str(inputs[name]).removeprefix(f"{workspace}/")
        for name in LOGGED_INPUTS.get(call["name"], ())
        if name in inputs
    ]
    text = redact(" ".join([call["name"], *details]), CANARY)

    return " ".join(text.split())[:MAX_CALL_LENGTH]


class StageLog:
    """Prints a stage's tool calls as they arrive, numbered from one."""

    def __init__(self, stage_name, workspace):
        self.stage_name = stage_name
        self.workspace = workspace
        self.call_count = 0

    def show(self, line):
        for call in tool_calls(line):
            self.call_count += 1
            # The prefix keeps a call from opening its line as a workflow command.
            print(f"[{self.stage_name} {self.call_count}] {describe_call(call, self.workspace)}", flush=True)
