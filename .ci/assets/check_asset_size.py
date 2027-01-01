#!/usr/bin/env python3
"""Reject staged source art and large files, or with --diff those committed since a base ref."""

import argparse
import os
import subprocess
import sys

LIMIT_KB = 500
LIMIT_BYTES = LIMIT_KB * 1024
SOURCE_ART = (".psd", ".psb", ".ase", ".aseprite", ".kra", ".clip", ".procreate", ".xcf")
LFS_POINTER = b"version https://git-lfs.github.com/spec/v1"
SUBMODULE_MODE = "160000"


def git(*arguments):
    return subprocess.run(["git", *arguments], stdout=subprocess.PIPE, check=True).stdout


def changed_files(base):
    """Return the mode, object id and path of each added or changed file."""

    compared = "--cached" if base is None else f"{base}...HEAD"
    output = git("diff", "--raw", "-z", "--no-abbrev", "--no-renames", "--diff-filter=d", compared, "--")
    fields = output.split(b"\0")[:-1]
    files = []

    for header, path in zip(fields[::2], fields[1::2]):
        _, mode, _, object_id, _ = header.decode().split()
        files.append((mode, object_id, os.fsdecode(path)))

    return files


def is_skipped(path):
    return path.endswith(".import") or path.startswith("addons/")


def is_source_art(path):
    return path.lower().endswith(SOURCE_ART)


def is_lfs_pointer(object_id):
    return git("cat-file", "blob", object_id).split(b"\n", 1)[0] == LFS_POINTER


def size_of(object_id):
    """Return the object's size in bytes, or None when git cannot read it."""

    try:
        return int(git("cat-file", "-s", object_id))
    except subprocess.CalledProcessError:
        return None


def parse_base(arguments):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--diff", metavar="BASE", help="check the files changed in BASE...HEAD")
    base = parser.parse_args(arguments).diff

    # An empty base would compare HEAD with itself and pass everything.
    if base == "":
        parser.error("--diff requires a base ref")

    return base


def main(arguments):
    found_source_art = False
    found_large_file = False
    found_unreadable_file = False

    for mode, object_id, path in changed_files(parse_base(arguments)):
        if is_skipped(path):
            continue

        # Runs before the pointer skip, since source art in LFS is rejected too.
        if is_source_art(path):
            print(f"error: {path} is a source art file", file=sys.stderr)
            found_source_art = True
            continue

        # A submodule's commit lives in another repository, so it has no size here.
        if mode == SUBMODULE_MODE:
            continue

        size = size_of(object_id)

        if size is None:
            print(f"error: cannot read the size of {path}", file=sys.stderr)
            found_unreadable_file = True
            continue

        if size > LIMIT_BYTES and not is_lfs_pointer(object_id):
            print(f"error: {path} is {size // 1024}KB, exceeds {LIMIT_KB}KB limit", file=sys.stderr)
            found_large_file = True

    if found_source_art:
        print("\nSource art stays out of the repo and goes on Proton Drive.", file=sys.stderr)
        print('See "Source files" in docs/process/art/tech-pipeline.md.', file=sys.stderr)

    if found_large_file:
        print("\nLarge binaries must be tracked via Git LFS, not committed directly.", file=sys.stderr)
        print("Run: git lfs track <pattern>", file=sys.stderr)

    return 1 if found_source_art or found_large_file or found_unreadable_file else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
