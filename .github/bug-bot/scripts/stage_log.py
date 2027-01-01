"""Describe a stage's tool calls for the public log,
leaving out the model's words and any file contents."""

import json

from secret_check import CANARY, redact
from stages import RUN_TESTS_TOOL

# The inputs that say what a tool looked at. Any other tool shows its name alone.
LOGGED_INPUTS = {
    "Read": ("file_path",),
    "Edit": ("file_path",),
    "Write": ("file_path",),
    "Grep": ("pattern", "path"),
    "Glob": ("pattern", "path"),
    "Skill": ("skill",),
    RUN_TESTS_TOOL: ("proof_test_name",),
}
MAX_CALL_LENGTH = 200


def public_line(text):
    """Return the text as one redacted line that the runner
    cannot read as a workflow command once prefixed."""

    printable = "".join(
        character if character.isprintable() else " " for character in redact(text, CANARY)
    )

    # The runner finds this older command form anywhere in a line, so a prefix does not stop it.
    return " ".join(printable.split()).replace("##[", "## [")


def tool_calls(line):
    """Return the tool calls in one line of the stream."""

    message = json.loads(line)

    if message.get("type") != "assistant":
        return []

    return [block for block in message["message"]["content"] if block.get("type") == "tool_use"]


def describe_call(call, workspace):
    """Return a tool call as one public line, with paths inside the workspace shortened."""

    inputs = call.get("input") or {}
    details = [
        str(inputs[name]).removeprefix(f"{workspace}/")
        for name in LOGGED_INPUTS.get(call["name"], ())
        if name in inputs
    ]

    return public_line(" ".join([call["name"], *details]))[:MAX_CALL_LENGTH]


class StageLog:
    """Prints a stage's tool calls as they arrive, numbered from one."""

    def __init__(self, stage_name, workspace):
        self.stage_name = stage_name
        self.workspace = workspace
        self.call_count = 0

    def show(self, line):
        """Print the line's tool calls, passing over a line
        of any other shape so the log never ends a run."""

        try:
            descriptions = [describe_call(call, self.workspace) for call in tool_calls(line)]
        except (AttributeError, KeyError, TypeError, ValueError):
            return

        for description in descriptions:
            self.call_count += 1
            # The prefix keeps a call from opening its line as a workflow command.
            print(f"[{self.stage_name} {self.call_count}] {description}", flush=True)
