#!/usr/bin/env python3
"""Run one bug bot stage through `claude -p`, reading its settings from the environment its workflow sets.
A stage that hits its turn, budget or time cap still counts as a result, so its partial diagnosis is kept."""

import json
import os
import signal
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "account"))

from secret_check import CANARY, holds_secret, redact
from stage_log import StageLog, public_line
from stages import (
    AGENTS_FILE,
    BOT_DIR,
    CAP_SUBTYPES,
    DENIED,
    PROTECTED_FOLDERS,
    SERVER_NAME,
    STAGES,
    STALLED,
    TIMED_OUT,
)
from usage_limit import is_limit_spent, record_both_spent


def permission_flags(stage_name, workspace):
    """Return the tool and permission flags for a stage, which may edit only its own folders of the workspace."""

    stage = STAGES[stage_name]
    # An Edit rule covers the Write tool too, and a double slash starts an absolute path.
    edits = [f"Edit(/{workspace}/{folder}/**)" for folder in stage["editable"]]
    protected = [f"Edit(/{workspace}/{folder}/**)" for folder in PROTECTED_FOLDERS]
    # A hidden file or folder could hold settings that git or another tool obeys.
    protected += [
        f"Edit(/{workspace}/{folder}/**/{name})"
        for folder in stage["editable"]
        for name in (".*", ".*/**")
    ]

    return [
        "--tools",
        stage["tools"],
        "--allowedTools",
        *stage["allowed"],
        *edits,
        "--disallowedTools",
        *DENIED,
        *protected,
        "--permission-prompts",
        "none",
    ]


def server_flags(stage_name, workspace):
    """Return the flags that start the stage's own tool server, none for a stage without one."""

    server = STAGES[stage_name].get("server")

    if server is None:
        return []

    configuration = {
        "mcpServers": {SERVER_NAME: {"command": "python3", "args": [str(server), str(workspace)]}}
    }

    return ["--mcp-config", json.dumps(configuration)]


def build_command(stage_name, staged, workspace, max_turns, max_budget):
    stage = STAGES[stage_name]

    return [
        "claude",
        "-p",
        "--output-format",
        "stream-json",
        "--verbose",
        # The staged folder is the working folder, so its project skills load and the checkout's settings stay out.
        "--setting-sources",
        "user,project",
        "--settings",
        str(BOT_DIR / "settings.json"),
        "--strict-mcp-config",
        *server_flags(stage_name, workspace),
        "--add-dir",
        str(workspace),
        "--agents",
        (staged / AGENTS_FILE).read_text(),
        "--agent",
        stage["agent"],
        "--append-system-prompt-file",
        str(BOT_DIR / "rules.md"),
        *permission_flags(stage_name, workspace),
        "--json-schema",
        stage["schema"].read_text(),
        "--no-session-persistence",
        "--max-turns",
        max_turns,
        "--max-budget-usd",
        max_budget,
    ]


def stage_environment(volley_ai_dir):
    return {
        **os.environ,
        "VOLLEY_AI_DIR": volley_ai_dir,
        "CLAUDE_CODE_DISABLE_AUTO_MEMORY": "1",
        "CLAUDE_CODE_DISABLE_CLAUDE_MDS": "1",
        "CLAUDE_CODE_SUBPROCESS_ENV_SCRUB": "1",
        "ENABLE_CLAUDEAI_MCP_SERVERS": "false",
        "DISABLE_AUTOUPDATER": "1",
        # A call waits for the whole suite, which the container ends after 15 minutes.
        "MCP_TOOL_TIMEOUT": str(20 * 60 * 1000),
    }


def run_claude(command, prompt_file, environment, folder, show_line, seconds):
    """Run claude to its end or its time limit, passing each line of its stream to show_line as it arrives.

    Return the finished process and whether it ran out of time."""

    lines = []
    timed_out = threading.Event()

    def stop(process):
        timed_out.set()
        os.killpg(process.pid, signal.SIGKILL)

    # A file takes stderr, as a full pipe that nobody reads would stall the run.
    with open(prompt_file) as prompt, tempfile.TemporaryFile("w+") as errors:
        with subprocess.Popen(
            command,
            stdin=prompt,
            stdout=subprocess.PIPE,
            stderr=errors,
            text=True,
            env=environment,
            cwd=folder,
            # Its own group lets the limit end every process claude started, any of which could hold the stream open.
            start_new_session=True,
        ) as process:
            limit = threading.Timer(seconds, stop, [process])
            limit.start()

            try:
                for line in process.stdout:
                    lines.append(line)
                    show_line(line)
            finally:
                limit.cancel()

        errors.seek(0)
        completed = subprocess.CompletedProcess(
            command, process.returncode, "".join(lines), errors.read()
        )

    return completed, timed_out.is_set()


def billable_tokens(usage):
    """Count the tokens that draw on the subscription, leaving out cheap cache reads."""

    return sum(
        usage.get(field, 0)
        for field in ("input_tokens", "output_tokens", "cache_creation_input_tokens")
    )


def last_assistant_text(messages):
    for message in reversed(messages):
        if message.get("type") != "assistant":
            continue

        texts = [
            block["text"] for block in message["message"]["content"] if block.get("type") == "text"
        ]

        if texts:
            return "\n".join(texts)

    return ""


def read_messages(stream_text):
    """Return the stream's messages, passing over a line that a killed run left unfinished."""

    messages = []

    for line in filter(str.strip, stream_text.splitlines()):
        try:
            messages.append(json.loads(line))
        except json.JSONDecodeError:
            continue

    return messages


def summarise_run(stream_text, timed_out=False):
    """Return the run's outcome, usage and diagnosis from its stream, or None when it ended with no result."""

    messages = read_messages(stream_text)
    results = [message for message in messages if message.get("type") == "result"]

    if not results and not timed_out:
        return None

    # A run that ran out of time before it said anything met an outage, and never worked the bug.
    is_stalled = not any(message.get("type") == "assistant" for message in messages)
    unfinished = {"subtype": STALLED if is_stalled else TIMED_OUT, "is_error": is_stalled}
    result = results[-1] if results else unfinished
    usage = result.get("usage") or {}
    first_turn = next((message for message in messages if message.get("type") == "assistant"), None)
    start = next(
        (message for message in messages if message.get("type") == "system" and "model" in message),
        {},
    )

    return {
        "model": start.get("model", "unknown model"),
        "failed_servers": [
            server["name"]
            for server in start.get("mcp_servers") or []
            if server.get("status") == "failed"
        ],
        "subtype": result["subtype"],
        "failed": result["is_error"] and result["subtype"] not in CAP_SUBTYPES,
        "num_turns": result.get("num_turns", 0),
        "cost_usd": result.get("total_cost_usd", 0),
        "billable_tokens": billable_tokens(usage),
        "first_turn_usage": (first_turn["message"].get("usage") or {}) if first_turn else {},
        "structured_output": result.get("structured_output"),
        "partial_text": last_assistant_text(messages),
    }


def withhold_secrets(run):
    """Return the run marked for whether its text held a secret, with that text dropped if it did."""

    if not holds_secret(json.dumps(run), CANARY):
        return {**run, "withheld": False}

    return {**run, "withheld": True, "structured_output": None, "partial_text": ""}


def loggable(stderr):
    """Return stderr redacted for the public log, each line prefixed so none is a workflow command."""

    return "".join(
        f"claude stderr: {public_line(line)}\n" for line in redact(stderr, CANARY).splitlines()
    )


def lacks_answer(run):
    """Return whether an uncapped, error-free run ended without its structured answer."""

    return (
        not run["failed"]
        and run["subtype"] not in CAP_SUBTYPES
        and run["structured_output"] is None
    )


def leave_to_fallback():
    """Ask the workflow to start the stage again on the fallback account."""

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write("account_spent=true\n")

    print(
        "This account has spent its usage limit, so the stage starts again on the fallback account."
    )

    return 0


def main():
    out_dir = Path(os.environ["OUT_DIR"])
    out_dir.mkdir(parents=True, exist_ok=True)
    staged = Path(os.environ["STAGED_DIR"])
    command = build_command(
        os.environ["STAGE"],
        staged,
        Path.cwd(),
        os.environ["MAX_TURNS"],
        os.environ["MAX_BUDGET_USD"],
    )
    completed, timed_out = run_claude(
        command,
        os.environ["PROMPT_FILE"],
        stage_environment(os.environ["VOLLEY_AI_DIR"]),
        staged,
        StageLog(os.environ["STAGE"], Path.cwd()).show,
        int(os.environ["MAX_MINUTES"]) * 60,
    )
    (out_dir / "stream.jsonl").write_text(completed.stdout)
    sys.stderr.write(loggable(completed.stderr))
    run = summarise_run(completed.stdout, timed_out)
    # The run record is uploaded as an artifact, and only this job knows the Claude token's value.
    run = run and withhold_secrets(run)
    spent = is_limit_spent(completed.stdout)

    # No record is left for the second run to be mistaken for.
    # A secret in the text still fails here.
    if spent and os.environ.get("ACCOUNT") == "main" and not (run and run["withheld"]):
        return leave_to_fallback()

    if spent and os.environ.get("ACCOUNT") == "fallback":
        record_both_spent()

    if run is None:
        print(f"::error::claude exited {completed.returncode} with no result message.")

        return 1

    # A run the time cap cut off while the limit refused it never worked the bug.
    if spent:
        run = {**run, "failed": True}

    (out_dir / "run.json").write_text(json.dumps(run))

    # The prove job still decides, so an agent that had to write blind does not fail the stage.
    if run["failed_servers"]:
        print("::error::The run_tests tool did not start, so the agent could not run its tests.")

    usage = (
        f"{run['num_turns']} turns, {run['billable_tokens']} billable tokens, ${run['cost_usd']}"
    )
    print(f"{run['subtype']}: {usage}, {run['model']}.")

    if run["withheld"]:
        print(
            "::error::The stage's text held something that looks like a secret, so it was withheld."
        )

        return 1

    if lacks_answer(run):
        print(
            "::error::The stage finished without a structured answer, so there is nothing to report."
        )

        return 1

    return 1 if run["failed"] else 0


if __name__ == "__main__":
    sys.exit(main())
