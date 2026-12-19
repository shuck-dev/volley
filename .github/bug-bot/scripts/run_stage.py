#!/usr/bin/env python3
"""Run one bug bot stage through `claude -p` and record its token usage.

Reads its settings from the environment, as bug-bot.yml sets them. Writes stream.jsonl and run.json to OUT_DIR.
A stage that hits its turn or budget cap still counts as a result, so its partial diagnosis is kept.
"""

import json
import os
import subprocess
import sys
from pathlib import Path

import selection

BOT_DIR = Path(__file__).resolve().parents[1]
# A stage that stops at its turn or budget cap still has its notes, so only other errors fail the job.
CAP_SUBTYPES = ("error_max_turns", "error_max_budget_usd")
# No allow rule names Read, Grep or Glob, so they reach only the working folders, where they need no approval.
HISTORY_COMMANDS = ("git log", "git show", "git diff", "git blame")
# A read of the runner's own files can leak the token, and these git flags write files or read any path.
DENIED = ["Read(//proc/**)", "Read(//sys/**)", "Read(//etc/**)", "Bash(git * --output*)", "Bash(git * --no-index*)"]
STAGES = {
    "root-cause": {
        "agent": "root-cause-analyst",
        "tools": "Read,Grep,Glob,Bash,Skill",
        "allowed": ["Skill", *[f"Bash({command}:*)" for command in HISTORY_COMMANDS]],
        "schema": BOT_DIR / "root-cause.schema.json",
    },
}


def build_command(stage_name, staged, max_turns, max_budget):
    stage = STAGES[stage_name]

    return [
        "claude", "-p",
        "--output-format", "stream-json", "--verbose",
        # The user source is empty on a runner, and project settings are left out so only the bot's own hooks run.
        "--setting-sources", "user",
        "--settings", str(BOT_DIR / "settings.json"),
        "--strict-mcp-config",
        "--add-dir", str(staged),
        "--agents", (staged / "agents.json").read_text(),
        "--agent", stage["agent"],
        "--append-system-prompt-file", str(BOT_DIR / "rules.md"),
        "--tools", stage["tools"],
        "--allowedTools", *stage["allowed"],
        "--disallowedTools", *DENIED,
        "--permission-prompts", "none",
        "--json-schema", stage["schema"].read_text(),
        "--no-session-persistence",
        "--max-turns", max_turns,
        "--max-budget-usd", max_budget,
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
    }


def last_assistant_text(messages):
    for message in reversed(messages):
        if message.get("type") != "assistant":
            continue

        texts = [block["text"] for block in message["message"]["content"] if block.get("type") == "text"]

        if texts:
            return "\n".join(texts)

    return ""


def summarise_run(stream_text):
    """Return the run's outcome, usage and diagnosis from its stream, or None when it ended with no result."""

    messages = [json.loads(line) for line in stream_text.splitlines() if line.strip()]
    results = [message for message in messages if message.get("type") == "result"]

    if not results:
        return None

    result = results[-1]
    usage = result.get("usage", {})
    first_turn = next((message for message in messages if message.get("type") == "assistant"), None)

    return {
        "subtype": result["subtype"],
        "is_error": result["is_error"] and result["subtype"] not in CAP_SUBTYPES,
        "num_turns": result.get("num_turns", 0),
        "cost_usd": result.get("total_cost_usd", 0),
        "usage": usage,
        "billable_tokens": selection.billable_tokens(usage),
        "first_turn_usage": first_turn["message"]["usage"] if first_turn else {},
        "structured_output": result.get("structured_output"),
        "partial_text": last_assistant_text(messages),
    }


def lacks_answer(run):
    """Return whether a run that was not capped or errored ended without the structured answer it was asked for."""

    return not run["is_error"] and run["subtype"] not in CAP_SUBTYPES and run["structured_output"] is None


def main():
    out_dir = Path(os.environ["OUT_DIR"])
    out_dir.mkdir(parents=True, exist_ok=True)
    command = build_command(
        os.environ["STAGE"], Path(os.environ["STAGED_DIR"]), os.environ["MAX_TURNS"], os.environ["MAX_BUDGET_USD"]
    )
    completed = subprocess.run(
        command,
        check=False,
        input=Path(os.environ["PROMPT_FILE"]).read_text(),
        capture_output=True,
        text=True,
        env=stage_environment(os.environ["VOLLEY_AI_DIR"]),
    )
    (out_dir / "stream.jsonl").write_text(completed.stdout)
    sys.stderr.write(completed.stderr)
    run = summarise_run(completed.stdout)

    if run is None:
        print(f"::error::claude exited {completed.returncode} with no result message.")

        return 1

    (out_dir / "run.json").write_text(json.dumps(run))
    print(f"{run['subtype']}: {run['num_turns']} turns, {run['billable_tokens']} billable tokens, ${run['cost_usd']}.")

    if lacks_answer(run):
        print("::error::The stage finished without a structured answer, so there is no diagnosis to report.")

        return 1

    return 1 if run["is_error"] else 0


if __name__ == "__main__":
    sys.exit(main())
