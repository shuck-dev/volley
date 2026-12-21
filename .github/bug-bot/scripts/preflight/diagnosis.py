"""Describe how the probe's claude run ended, for the public job log.
Agent text can echo the canary or a token, and a line starting with :: is a workflow command, so the text is redacted and kept to one line."""

import json
import os
import re

TEXT_LIMIT = 500
SECRET_VARIABLES = ("CLAUDE_CODE_OAUTH_TOKEN", "ANTHROPIC_API_KEY", "LINEAR_API_KEY")
TOKEN_SHAPE = re.compile(r"sk-ant-[A-Za-z0-9_-]+")


def stream_events(stream_text):
    for line in filter(str.strip, stream_text.splitlines()):
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue

        if isinstance(event, dict):
            yield event


def last_agent_text(events):
    """Return the agent's last text block, or the result message when the agent said nothing."""

    text = ""

    for event in events:
        body = event.get("message")

        if event.get("type") == "assistant" and isinstance(body, dict):
            blocks = [block for block in body.get("content") or [] if isinstance(block, dict) and block.get("type") == "text"]
            text = blocks[-1].get("text", "") if blocks else text

        if event.get("type") == "result" and not text:
            text = str(event.get("result") or "")

    return text


def secret_values(canary):
    return [canary, *filter(None, (os.environ.get(name, "") for name in SECRET_VARIABLES))]


def holds_secret(text, canary):
    """Return whether the text holds the canary, a secret's value or anything shaped like a token.

    Only the plain text is matched; a secret re-encoded by the agent is out of scope."""

    return any(secret in text for secret in secret_values(canary)) or bool(TOKEN_SHAPE.search(text))


def redact(text, canary):
    for secret in secret_values(canary):
        text = text.replace(secret, "[redacted]")

    return TOKEN_SHAPE.sub("[redacted]", text)


def one_line(text, canary, keep_end=False):
    """Redact first and cut after, so a secret split by the cut cannot leave a fragment."""

    shown = " ".join(redact(text, canary).split())

    if len(shown) <= TEXT_LIMIT:
        return shown

    return "[cut] " + shown[-TEXT_LIMIT:] if keep_end else shown[:TEXT_LIMIT] + " [cut]"


def describe_run(exit_code, stdout, stderr, canary, include_text=True):
    """Return log lines giving the exit code, result subtype, the agent's last text and the tail of stderr.

    The text and stderr are left out when a secret leaked, so the log never repeats what the agent read."""

    events = list(stream_events(stdout))
    results = [event for event in events if event.get("type") == "result"]
    result = results[-1] if results else {}
    outcome = one_line(f"subtype {result.get('subtype')}, is_error {result.get('is_error')}", canary)
    lines = [f"claude exit code: {exit_code}", f"result: {outcome}"]

    if include_text:
        lines.append(f"agent last text: {one_line(last_agent_text(events), canary)}")
        lines.append(f"stderr tail: {one_line(stderr, canary, keep_end=True)}")

    return lines
