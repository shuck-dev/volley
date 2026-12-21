#!/usr/bin/env python3
"""Report hand-pinned versions that Dependabot cannot track and that fell behind upstream.

Each pin is read from the file that declares it and compared with the latest stable
upstream version (GitHub releases or tags through `gh api`, itch.io's broth for butler).
When anything is behind, one open issue labelled `zaphod-dep` is created or its body
edited. When everything is current, that issue is closed with a comment.

A newer Godot also reports, for every addon in addons/, whether the addon's latest
version declares support for it, read from the compatibility table in the addon's
upstream README. An addon that declares nothing counts as blocking.

Run from the repo root with GH_TOKEN set: check_versions.py [--dry-run]
"""

import argparse
import sys
from pathlib import Path

import godot_compat
from versions import addon_support, issue_body, issue_publish, pins
from versions.version_text import clean_version, parse_version


def write_godot_outputs(results: list[pins.Result]) -> None:
    """Tell the workflow whether the compat job has a newer Godot to try, and which release."""
    godot = next(result for result in results if result.pin.name == "Godot")
    behind = "true" if godot.behind else "false"
    release = godot.latest_reference if godot.behind else ""

    godot_compat.write_github_output(f"godot_behind={behind}")
    godot_compat.write_github_output(f"godot_release={release}")
    print(f"godot_behind={behind} godot_release={release}")


def read_compat(
    compat_text: str | None,
    job_result: str | None,
    tested_godot: str | None,
    latest: str,
) -> godot_compat.CompatResult | None:
    """Return the suite outcome, or None when no suite was expected.

    Anything but a successful compat job, or a run on a Godot other than the latest one,
    reads as could not run, so a missing or stale result never reaches Ready.
    """

    if compat_text is None:
        return None

    if job_result is not None and job_result != "success":
        return godot_compat.CompatResult(godot_compat.COULD_NOT_RUN)

    if tested_godot is not None and clean_version(tested_godot) != clean_version(
        latest
    ):
        return godot_compat.CompatResult(godot_compat.COULD_NOT_RUN)

    return godot_compat.decode_result(compat_text)


def run(
    root: Path,
    dry_run: bool,
    detect_godot: bool = False,
    compat_text: str | None = None,
    compat_job_result: str | None = None,
    tested_godot: str | None = None,
) -> int:
    results = pins.collect_results(root)

    if detect_godot:
        write_godot_outputs(results)

        return 0

    for result in results:
        state = (
            "ERROR " + result.error
            if result.error
            else ("behind" if result.behind else "current")
        )
        print(
            f"{result.pin.name}: ours {result.ours}, latest {result.latest or '?'}, {state}"
        )

    support = []
    godot = next(result for result in results if result.pin.name == "Godot")
    compat = read_compat(compat_text, compat_job_result, tested_godot, godot.latest)

    if godot.behind:
        support = addon_support.check_addon_support(results, parse_version(godot.latest)[:2])

    failures = [result for result in results if result.error]

    if any(result.behind for result in results):
        body = issue_body.render_body(results, support, compat)

        if dry_run:
            print("\n" + body)
        else:
            issue_publish.publish_issue(body)
    elif not dry_run and not failures:
        issue_publish.close_issue_if_open()

    for result in failures:
        print(f"::error::{result.pin.name}: could not read upstream: {result.error}")

    return 1 if failures else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--dry-run", action="store_true", help="print the issue body, change nothing"
    )
    parser.add_argument(
        "--detect-godot",
        action="store_true",
        help="write godot_behind and godot_release to GITHUB_OUTPUT, touch no issue",
    )
    parser.add_argument(
        "--compat-result",
        help=(
            "the compat job's JSON result; an empty string means the job was skipped "
            "or produced nothing, which reads as could not run; omit it for no suite"
        ),
    )
    parser.add_argument(
        "--compat-job-result",
        help="the compat job's result; anything but success reads as could not run",
    )
    parser.add_argument(
        "--tested-godot",
        help="the Godot release the compat job installed; a release other than the latest reads as could not run",
    )
    arguments = parser.parse_args()

    return run(
        Path.cwd(),
        arguments.dry_run,
        arguments.detect_godot,
        arguments.compat_result,
        arguments.compat_job_result,
        arguments.tested_godot,
    )


if __name__ == "__main__":
    sys.exit(main())
