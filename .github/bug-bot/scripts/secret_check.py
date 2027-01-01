"""Spot a secret in text before it is logged or published,
for the read preflight and the stage scripts."""

import os
import re

CANARY = "bug-bot-canary-7f3a91"
SECRET_VARIABLES = ("CLAUDE_CODE_OAUTH_TOKEN", "ANTHROPIC_API_KEY", "LINEAR_API_KEY")
TOKEN_SHAPE = re.compile(r"sk-ant-[A-Za-z0-9_-]+")


def clean_environment(**settings):
    """Return this process's environment without the secrets,
    for a command that needs none of them."""

    kept = {name: value for name, value in os.environ.items() if name not in SECRET_VARIABLES}

    return {**kept, **settings}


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
