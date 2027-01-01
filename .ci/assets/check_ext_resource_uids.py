#!/usr/bin/env python3
"""Fail when an ext_resource path names a missing file or declares another file's uid."""

import os
import re
import subprocess
import sys

EXT_RESOURCE = re.compile(
    r'^\[ext_resource\b[^\n]*?\buid="(uid://[^"]+)"[^\n]*?\bpath="(res://[^"]+)"', re.MULTILINE
)
HEADER_UID = re.compile(r'^\[gd_(?:scene|resource)\b[^\n]*?\buid="(uid://[^"]+)"')
IMPORT_UID = re.compile(r'^uid="(uid://[^"]+)"', re.MULTILINE)


def tracked_files():
    result = subprocess.run(
        ["git", "ls-files", "-z", "*.tscn", "*.tres"], capture_output=True, text=True, check=True
    )

    paths = [path for path in result.stdout.split("\0") if path and not path.startswith("addons/")]

    # The index still lists a file deleted from the working tree until the deletion is staged.
    return [path for path in paths if os.path.exists(path)]


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def real_uid(path):
    if os.path.exists(path + ".uid"):
        return read(path + ".uid").strip()

    if os.path.exists(path + ".import"):
        found = IMPORT_UID.search(read(path + ".import"))

        return found.group(1) if found else None

    if path.endswith((".tscn", ".tres")) and os.path.exists(path):
        found = HEADER_UID.match(read(path).split("\n", 1)[0])

        return found.group(1) if found else None

    return None


def main():
    failures = []

    for source in tracked_files():
        for found in EXT_RESOURCE.finditer(read(source)):
            declared, target = found.group(1), found.group(2)[len("res://") :]

            # The report quotes what it reads, so a path must not reach files outside the project.
            if os.path.isabs(target) or ".." in target.split("/"):
                failures.append(f"{source}: ext_resource path res://{target} leaves the project")
                continue

            if not os.path.exists(target):
                failures.append(f"{source}: ext_resource path res://{target} does not exist")
                continue

            actual = real_uid(target)

            if actual is not None and actual != declared:
                failures.append(f"{source}: {target} declares {declared}, its real uid is {actual}")

    for failure in failures:
        print(failure, file=sys.stderr)

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
