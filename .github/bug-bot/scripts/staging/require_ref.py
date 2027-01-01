#!/usr/bin/env python3
"""Fail unless VOLLEY_AI_REF is a full 40-character commit sha,
so a run stops before it claims a bug it cannot analyse."""

import os
import re
import sys


def main():
    if not re.fullmatch(r"[0-9a-f]{40}", os.environ.get("VOLLEY_AI_REF", "")):
        print(
            "::error::Set the repository variable BUG_BOT_VOLLEY_AI_REF "
            "to a full 40-character volley-ai commit sha."
        )

        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
