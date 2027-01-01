#!/usr/bin/env python3
"""Gate a GUT run on its output: fail on errors and per-test orphans, report warnings, \
print the summary.

Reads the output from a file or stdin. Local runs (run_gut.sh) and CI (test.yml) both call this, so
they accept and reject the same output. --github adds workflow annotations,
--step-summary writes the run summary to the GitHub step summary instead of gating."""

import argparse
import os
import re
import sys
from pathlib import Path

MAX_LINES_SHOWN = 30

ANSI_COLOUR = re.compile(r"\x1b\[[0-9;]*m")

MEDIA_EXTENSIONS = (
    "png|webp|exr|hdr|gif|apng|wav|ogg|mp3|flac|mp4|webm|mov|ogv|psd|aseprite|ase|kra|svg"
)

# The cold-cache UID warning class.
# See godotengine/godot#101677, godotengine/godot#115205 and godotengine/godot#109636.
COLD_UID_WARNING = re.compile(
    r"^WARNING: .* ext_resource, invalid UID: .* using text path instead: (res://[^ ]+)"
)
# A scene or theme names a resource Godot could not find, as the file and then the missing resource.
MISSING_REFERENCE = re.compile(
    r"^ERROR: (res://[^ :]+):[0-9]+ - Parse Error: \[ext_resource\] "
    r"referenced non-existent resource at: (res://[^ ]+?)\.?$"
)
FAILED_LOADING = re.compile(r"^ERROR: Failed loading resource: (res://[^ ]+)\.")
MEDIA_PATH = re.compile(rf"\.({MEDIA_EXTENSIONS})$")
# Audio that is an LFS pointer has no imported copy, which Godot reports besides the file itself.
MISSING_IMPORTED_AUDIO = re.compile(
    r"^ERROR: (Cannot open file .|Failed loading resource: )"
    r"res://\.godot/imported/[^ ]+\.(wav|ogg|mp3|flac)-[0-9a-f]+\.[a-z0-9]+"
)
WARNING_LINE = re.compile(r"^(WARNING|USER WARNING):")
ERROR_LINE = re.compile(r"^(ERROR|SCRIPT ERROR|USER ERROR):")
ORPHAN_LINE = re.compile(r"^\s+[1-9][0-9]* Orphans")
SUMMARY_LINE = re.compile(
    r"Run Summary|^Scripts|^Tests|Passing Tests|Failing Tests"
    r"|^Asserts|^Time|All tests passed|failing tests"
)

NO_SUMMARY_TEXT = "No summary output found"


class Findings:
    """What the gate found, each as (line number, line)."""

    def __init__(self):
        self.warnings = []
        self.errors = []
        self.orphans = []


def strip_colour(text):
    return ANSI_COLOUR.sub("", text)


def is_missing_art(path):
    return path.startswith("res://assets/") and MEDIA_PATH.search(path) is not None


def classify(lines):
    findings = Findings()
    cold_paths = set()
    missing_art_users = set()

    for number, line in enumerate(lines, start=1):
        cold = COLD_UID_WARNING.match(line)

        if cold:
            cold_paths.add(cold.group(1))
            continue

        missing = MISSING_REFERENCE.match(line)

        if missing:
            user, target = missing.groups()

            # A theme or scene with missing art fails whole, and so does whatever references it.
            if is_missing_art(target) or target in missing_art_users:
                missing_art_users.add(user)
            else:
                findings.errors.append((number, line))

            continue

        if MISSING_IMPORTED_AUDIO.match(line):
            continue

        failed_loading = FAILED_LOADING.match(line)

        if failed_loading:
            path = failed_loading.group(1)

            # A lone Failed-loading ERROR (a broken .tres, a missing scene) still fails the gate.
            if (
                path not in cold_paths
                and path not in missing_art_users
                and not MEDIA_PATH.search(path)
            ):
                findings.errors.append((number, line))

            continue

        if WARNING_LINE.match(line):
            findings.warnings.append((number, line))
        elif ERROR_LINE.match(line):
            findings.errors.append((number, line))
        elif ORPHAN_LINE.match(line):
            findings.orphans.append((number, line))

    return findings


def summary_highlights(lines):
    return [line for line in lines if SUMMARY_LINE.search(line)]


def report(items, title, level, github):
    """Print a finding group, capped, under a workflow annotation or a plain trailing line."""
    shown = [f"{number}:{line}" for number, line in items[:MAX_LINES_SHOWN]]
    hidden = len(items) - len(shown)

    if hidden:
        shown.append(f"... and {hidden} more")

    if github:
        print(f"::{level}::{title}")

    print("\n".join(shown))

    if not github:
        print(f"ci gate: {title}")


def run_gate(lines, github):
    findings = classify(lines)

    if findings.warnings:
        report(findings.warnings, "Warnings in test output (non-blocking)", "warning", github)

    if findings.errors:
        report(findings.errors, "Errors in test output", "error", github)

    if findings.orphans:
        report(
            findings.orphans, "Per-test orphans detected (nodes left in the tree)", "error", github
        )

    if findings.errors or findings.orphans:
        return 1

    print("\n".join(summary_highlights(lines)))

    return 0


def write_step_summary(lines, destination):
    highlights = summary_highlights(lines) or [NO_SUMMARY_TEXT]

    with open(destination, "a", encoding="utf-8") as summary:
        summary.write("## Run Tests Summary\n```\n" + "\n".join(highlights) + "\n```\n")


def read_lines(path):
    if path is None:
        text = sys.stdin.buffer.read().decode("utf-8", errors="replace")
    else:
        text = Path(path).read_text(encoding="utf-8", errors="replace")

    return strip_colour(text).splitlines()


def parse_arguments(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("output", nargs="?", help="GUT output file; stdin when omitted")
    parser.add_argument(
        "--github", action="store_true", help="print ::warning:: and ::error:: annotations"
    )
    parser.add_argument(
        "--step-summary",
        action="store_true",
        help="append the run summary to $GITHUB_STEP_SUMMARY and skip the gate",
    )

    return parser.parse_args(argv)


def main(argv=None):
    arguments = parse_arguments(argv)

    try:
        lines = read_lines(arguments.output)
    except OSError as problem:
        # A missing output file means the run died before GUT started, so there is nothing to show.
        if not arguments.step_summary:
            print(f"ci gate: cannot read test output: {problem}", file=sys.stderr)

            return 2

        lines = []

    if arguments.step_summary:
        destination = os.environ.get("GITHUB_STEP_SUMMARY")

        if not destination:
            print("ci gate: GITHUB_STEP_SUMMARY is not set", file=sys.stderr)

            return 2

        write_step_summary(lines, destination)

        return 0

    return run_gate(lines, arguments.github)


if __name__ == "__main__":
    sys.exit(main())
