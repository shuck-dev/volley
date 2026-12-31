#!/usr/bin/env python3
"""Put the game's folders back to the last commit, so the fallback account's fix starts clean.
Usage: start_over.py, run from the edited checkout. No git runs where the agent can write."""

import shutil
import sys
import tempfile
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

from stages import EDITABLE_FOLDERS
from workspace_edits import clone_clean


def restore_folders(workspace, clean):
    """Replace each editable folder of the workspace with the clean copy's."""

    for folder in EDITABLE_FOLDERS:
        if (workspace / folder).exists():
            shutil.rmtree(workspace / folder)

        if (clean / folder).exists():
            shutil.copytree(clean / folder, workspace / folder, symlinks=True)


def main():
    workspace = Path.cwd()

    with tempfile.TemporaryDirectory() as folder:
        clean = Path(folder) / "clean"
        clone_clean(workspace, clean)
        restore_folders(workspace, clean)

    print("Undid the first run's edits.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
