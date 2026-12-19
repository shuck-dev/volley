#!/usr/bin/env python3
"""Build a stage's prompt: the stage text, then the issue wrapped as untrusted content.
Usage: prompt.py <stage text> <pick.json>"""

import html
import json
import sys
from pathlib import Path


def wrap_untrusted_issue(identifier, title, description):
    """Wrap the issue text so a closing tag inside it cannot end the wrapper."""

    return (
        f'<untrusted-content source="linear issue {html.escape(identifier, quote=True)}">\n'
        f"<title>{html.escape(title, quote=False)}</title>\n"
        f"<description>\n{html.escape(description, quote=False)}\n</description>\n"
        "</untrusted-content>"
    )


def main():
    stage_text = Path(sys.argv[1]).read_text()
    pick = json.loads(Path(sys.argv[2]).read_text())
    issue = wrap_untrusted_issue(pick["identifier"], pick["title"], pick["description"])
    print(f"{stage_text.strip()}\n\n{issue}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
