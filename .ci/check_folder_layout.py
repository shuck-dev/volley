#!/usr/bin/env python3
"""Reject a folder that holds more than ten direct files of any type.
Sidecars, files in the repository root, addons, .github/workflows and docs/spikes do not count, subfolder files count toward their own folder, and only folders a change touches are checked."""

import collections
import os
import subprocess
import sys

LIMIT = 10
SIDECAR_SUFFIXES = (".import", ".uid")
EXCLUDED_PREFIX = "addons/"
# GitHub reads workflows from one flat folder, and the spikes are a dated archive with an index.
EXEMPT_FOLDERS = {".github/workflows", "docs/spikes"}
SECTION = "CODE_STYLE.md, Folder layout"


def normalised(path):
    """Return the repository-relative path with forward slashes and no leading ./."""

    return path.replace("\\", "/").removeprefix("./")


def is_counted(path):
    """Return whether the path is a non-sidecar file in a checked folder."""

    normalised_path = normalised(path)

    return (
        not normalised_path.endswith(SIDECAR_SUFFIXES)
        and not normalised_path.startswith(EXCLUDED_PREFIX)
        and folder_of(normalised_path) not in EXEMPT_FOLDERS
        and folder_of(normalised_path) != "."
    )


def folder_of(path):
    """Return the repository-relative folder holding the path, or . for the root."""

    return os.path.dirname(normalised(path)) or "."


def changed_folders(paths):
    """Return the folders a change touches that hold counted files."""

    return {folder_of(path) for path in paths if is_counted(path)}


def folder_counts(paths):
    """Return the number of counted direct files in each folder."""
    counts = collections.Counter()

    for path in paths:
        if is_counted(path):
            counts[folder_of(path)] += 1

    return counts


def violations(folders, counts):
    """Yield each checked folder that holds more than the limit, with its count."""

    for folder in sorted(folders):
        count = counts.get(folder, 0)

        if count > LIMIT:
            yield folder, count


def tracked_files():
    """Return every file git tracks."""

    result = subprocess.run(["git", "ls-files", "-z"], capture_output=True, text=True, check=True)

    return [path for path in result.stdout.split("\0") if path]


def main(paths):
    """Check the touched folders and return 1 when any exceeds the limit."""
    counts = folder_counts(tracked_files())
    failed = False

    for folder, count in violations(changed_folders(paths), counts):
        failed = True
        print(
            f"{folder}: holds {count} direct files, "
            f"split the folder to at most {LIMIT}, see {SECTION}"
        )

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
