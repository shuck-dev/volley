#!/usr/bin/env python3
"""Tell the workflow whether the diagnosis handed the bug to the fix stage.
Usage: hand_off.py <root-cause run.json>"""

import json
import os
import sys
from pathlib import Path


def is_handed_off(run):
    """Return whether the diagnosis asks for a fix that a headless test can prove."""

    output = run["structured_output"]

    if run["withheld"] or output is None:
        return False

    return output["outcome"] == "hand_off" and output["headless_reproducible"]


def main():
    handed_off = is_handed_off(json.loads(Path(sys.argv[1]).read_text()))

    with open(os.environ["GITHUB_OUTPUT"], "a") as output_file:
        output_file.write(f"handed_off={str(handed_off).lower()}\n")

    print(
        "Handed to the fix stage." if handed_off else "Diagnosis only, so there is nothing to fix."
    )

    return 0


if __name__ == "__main__":
    sys.exit(main())
