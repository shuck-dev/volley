#!/usr/bin/env python3
"""List temporary assets (*.tmp.*) and, with --release, fail if the project references any."""

import re
import subprocess
import sys

SCANNED = (".gd", ".tres", ".tscn")
SCANNED_NAMES = ("project.godot",)
TEMPORARY_PATH = re.compile(r"res://[^\"'\s)\]]*\.tmp\.[^\"'\s)\]]*")
UID_LINE = re.compile(r'^uid="(uid://[^"]+)"', re.MULTILINE)
UID_REFERENCE = re.compile(r"uid://[a-z0-9]+")


def tracked_files():
    result = subprocess.run(["git", "ls-files", "-z"], capture_output=True, text=True, check=True)

    return [path for path in result.stdout.split("\0") if path]


def is_temporary_asset(path):
    return ".tmp." in path.rsplit("/", 1)[-1] and not path.endswith(".import")


def uid_of(path, files):
    sidecar = path + ".import"

    if sidecar not in files:
        return None

    with open(sidecar, encoding="utf-8") as handle:
        found = UID_LINE.search(handle.read())

    return found.group(1) if found else None


def is_scanned(path):
    return path.endswith(SCANNED) or path.rsplit("/", 1)[-1] in SCANNED_NAMES


def find_references(files, uids):
    found = []

    for path in files:
        if not is_scanned(path) or path.startswith("addons/"):
            continue

        with open(path, encoding="utf-8", errors="replace") as handle:
            for number, line in enumerate(handle, 1):
                if TEMPORARY_PATH.search(line) or any(
                    uid in uids for uid in UID_REFERENCE.findall(line)
                ):
                    found.append(f"{path}:{number}: {line.strip()}")

    return found


def main():
    release = "--release" in sys.argv[1:]
    files = tracked_files()
    file_set = set(files)
    assets = sorted(path for path in files if is_temporary_asset(path))
    uids = {uid for uid in (uid_of(path, file_set) for path in assets) if uid}

    print(f"{len(assets)} temporary assets:")

    for path in assets:
        print(f"  {path}")

    references = find_references(files, uids)

    if references:
        print(f"{len(references)} references to temporary assets:")

        for reference in references:
            print(f"  {reference}")

    if release and references:
        print(
            "Release blocked: replace the temporary art, then drop its references.", file=sys.stderr
        )

        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
