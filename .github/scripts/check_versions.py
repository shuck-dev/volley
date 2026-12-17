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
import json
import re
import subprocess
import sys
import urllib.request
from dataclasses import dataclass
from pathlib import Path

import godot_compat

ISSUE_TITLE = "Versions Dependabot cannot track are behind"
ISSUE_LABEL = "zaphod-dep"
BUTLER_LATEST_URL = "https://broth.itch.zone/butler/linux-amd64/LATEST"
REQUEST_TIMEOUT_SECONDS = 30

# Stable versions only, such as "v9.7.1", "4.8-stable" and "15.32.0", as a pre-release suffix fails the match.
VERSION_PATTERN = re.compile(
    r"^v?([0-9]+)\.([0-9]+)(?:\.([0-9]+))?(?:-stable)?$", re.ASCII
)
# Branch names such as godot_4_7, godot-4.8 or 4.8, but not godot-4 (no minor).
VERSION_BRANCH_PATTERN = re.compile(r"^(?:godot[_-]?)?([0-9]+)[_.-]([0-9]+)$", re.ASCII)
README_ROW_VERSION = re.compile(r"\[([0-9]+(?:\.[0-9]+)+)\]", re.ASCII)
MAJOR_MINOR = re.compile(r"([0-9]+)\.([0-9]+)", re.ASCII)

# The upstream repository of each addon directory. A new addon fails loudly until it is added.
ADDON_REPOSITORIES = {
    "gut": "bitwes/Gut",
    "gdfxr": "timothyqiu/gdfxr",
}

GODOT_BUMP_NOTE = (
    "Also bump the GODOT_*_SHA256 values and `config/features` in project.godot."
)
BUTLER_BUMP_NOTE = "Also bump BUTLER_SHA256."


@dataclass(frozen=True)
class Pin:
    name: str
    files: tuple[str, ...]
    pattern: str
    source: str
    repository: str = ""
    bump_note: str = ""


@dataclass
class Result:
    pin: Pin
    ours: str
    latest: str = ""
    latest_reference: str = ""
    error: str = ""

    @property
    def behind(self) -> bool:
        return not self.error and parse_version(self.ours) < parse_version(self.latest)


@dataclass
class AddonSupport:
    name: str
    latest: str
    declared: str
    supported: bool
    version_branch: str = "could not check"
    default_branch_activity: str = "could not check"


def parse_version(text: str) -> tuple[int, int, int]:
    match = VERSION_PATTERN.match(text.strip())

    if not match:
        raise ValueError(f"not a stable version: {text!r}")

    major, minor, patch = match.groups(default="0")

    return int(major), int(minor), int(patch)


def clean_version(text: str) -> str:
    return text.strip().removeprefix("v").removesuffix("-stable")


def gh(*arguments: str, stdin: str | None = None) -> str:
    result = subprocess.run(
        ["gh", *arguments], input=stdin, capture_output=True, text=True, check=False
    )

    if result.returncode != 0:
        raise RuntimeError(
            f"gh {' '.join(arguments[:2])} failed: {result.stderr.strip()}"
        )

    return result.stdout


def latest_release(repository: str) -> str:
    return gh("api", f"repos/{repository}/releases/latest", "--jq", ".tag_name").strip()


def latest_tag(repository: str) -> str:
    """Tags lead the 'latest release' for GUT and gdfxr has no releases, so read the tags."""
    names = gh(
        "api", "--paginate", f"repos/{repository}/tags", "--jq", ".[].name"
    ).split()
    stable = [name for name in names if VERSION_PATTERN.match(name)]

    if not stable:
        raise RuntimeError(f"{repository} has no stable tag")

    return max(stable, key=parse_version)


def latest_butler() -> str:
    with urllib.request.urlopen(
        BUTLER_LATEST_URL, timeout=REQUEST_TIMEOUT_SECONDS
    ) as response:
        return response.read().decode().strip()


def default_branch(repository: str) -> str:
    return gh("api", f"repos/{repository}", "--jq", ".default_branch").strip()


def branch_names(repository: str) -> list[str]:
    return gh(
        "api", "--paginate", f"repos/{repository}/branches", "--jq", ".[].name"
    ).split()


def commits_since(repository: str, tag: str, branch: str) -> int:
    count = gh(
        "api", f"repos/{repository}/compare/{tag}...{branch}", "--jq", ".ahead_by"
    )

    return int(count)


def head_commit_date(repository: str, branch: str) -> str:
    return gh(
        "api", f"repos/{repository}/commits/{branch}", "--jq", ".commit.committer.date"
    ).strip()


def readme_text(repository: str) -> str:
    return gh(
        "api", f"repos/{repository}/readme", "-H", "Accept: application/vnd.github.raw"
    )


def fetch_latest(pin: Pin) -> str:
    """Return the upstream version as upstream names it, such as 'v9.7.1' or '4.8-stable'."""

    if pin.source == "release":
        return latest_release(pin.repository)

    if pin.source == "tag":
        return latest_tag(pin.repository)

    if pin.source == "butler":
        return latest_butler()

    raise ValueError(f"unknown source {pin.source!r} for {pin.name}")


def tracked_plugin_files(root: Path) -> list[Path]:
    """Addons git tracks; a gitignored local addon has no upstream to compare."""
    listing = subprocess.run(
        ["git", "ls-files", "addons/*/plugin.cfg"],
        cwd=root,
        capture_output=True,
        text=True,
        check=True,
    )

    return [root / line for line in sorted(listing.stdout.splitlines())]


def build_pins(root: Path) -> list[Pin]:
    pins = [
        Pin(
            "Godot",
            (
                ".github/workflows/test.yml",
                ".github/workflows/publish.yml",
                ".github/workflows/release.yml",
            ),
            r'GODOT_VERSION: "([^"]+)"',
            "release",
            "godotengine/godot",
            GODOT_BUMP_NOTE,
        ),
        Pin(
            "butler",
            (".github/workflows/publish.yml", ".github/workflows/release.yml"),
            r'BUTLER_VERSION: "([^"]+)"',
            "butler",
            bump_note=BUTLER_BUMP_NOTE,
        ),
        Pin(
            "gitleaks",
            (".github/workflows/lint.yml",),
            r'GITLEAKS_VERSION: "([^"]+)"',
            "release",
            "gitleaks/gitleaks",
        ),
        Pin(
            "actionlint",
            (".github/workflows/lint.yml",),
            r'ACTIONLINT_VERSION: "([^"]+)"',
            "release",
            "rhysd/actionlint",
        ),
    ]

    for plugin_file in tracked_plugin_files(root):
        directory = plugin_file.parent.name

        if directory not in ADDON_REPOSITORIES:
            raise RuntimeError(
                f"addons/{directory} has no upstream in ADDON_REPOSITORIES"
            )

        pins.append(
            Pin(
                f"{directory} addon",
                (plugin_file.relative_to(root).as_posix(),),
                r'^version="([^"]+)"',
                "tag",
                ADDON_REPOSITORIES[directory],
            )
        )

    return pins


def read_ours(root: Path, pin: Pin) -> str:
    """Read the pin from every file that declares it; the files must agree."""
    found = {}

    for file in pin.files:
        match = re.search(pin.pattern, (root / file).read_text(), re.MULTILINE)

        if not match:
            raise RuntimeError(f"{pin.name}: no match for {pin.pattern!r} in {file}")

        found[file] = clean_version(match.group(1))

    if len(set(found.values())) > 1:
        raise RuntimeError(f"{pin.name}: files disagree: {found}")

    return next(iter(found.values()))


def check_pin(root: Path, pin: Pin) -> Result:
    result = Result(pin, read_ours(root, pin))

    try:
        result.latest_reference = fetch_latest(pin)
        result.latest = clean_version(result.latest_reference)
        parse_version(result.latest)
    except (RuntimeError, ValueError, OSError) as error:
        result.error = " ".join(str(error).split())

    return result


def normalise_range(cell: str) -> str:
    """Reduce a README cell to '4.3 - 4.4' or '4.7', so no upstream text reaches the issue."""
    bounds = sorted(
        tuple(int(part) for part in match) for match in MAJOR_MINOR.findall(cell)
    )

    if not bounds:
        return ""

    low, high = bounds[0], bounds[-1]

    if low == high:
        return f"{low[0]}.{low[1]}"

    return f"{low[0]}.{low[1]} - {high[0]}.{high[1]}"


def declared_godot_range(readme: str, addon_version: str) -> str:
    """Return the normalised Godot range of the README row for this addon version, or ''."""

    for line in readme.splitlines():
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]

        if len(cells) < 2:
            continue

        match = README_ROW_VERSION.search(cells[0])

        if match and match.group(1) == addon_version:
            return normalise_range(cells[1])

    return ""


def range_covers(declared: str, target: tuple[int, int]) -> bool:
    """True when a declared range such as '4.3.x - 4.4.x' or '4.7.x' includes target."""
    bounds = [
        tuple(int(part) for part in match) for match in MAJOR_MINOR.findall(declared)
    ]

    if not bounds:
        return False

    return min(bounds) <= target <= max(bounds)


def newest_version_branch(names: list[str]) -> str:
    """The branch named for the highest Godot major.minor, or '' when none is."""
    matches = {}

    for name in names:
        match = VERSION_BRANCH_PATTERN.match(name)

        if match:
            matches[name] = tuple(int(part) for part in match.groups())

    if not matches:
        return ""

    return max(matches, key=matches.get)


def describe_commits(repository: str, result: Result, branch: str) -> str:
    """Numbers and a date only: commits since the latest tag, and the branch head's date."""
    count = commits_since(repository, result.latest_reference, branch)
    date = head_commit_date(repository, branch)

    if not re.match(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}", date, re.ASCII):
        raise RuntimeError(f"unexpected commit date {date!r}")

    return f"{count} commits since {result.latest}, last commit {date[:10]}"


def describe_activity(result: Result) -> tuple[str, str]:
    """Return the newest version branch cell and the default branch cell, informational only."""
    repository = result.pin.repository

    try:
        branch = newest_version_branch(branch_names(repository))
        version_branch = "none"

        if branch:
            version_branch = (
                f"`{branch}`: {describe_commits(repository, result, branch)}"
            )

        default_activity = describe_commits(
            repository, result, default_branch(repository)
        )
    except (RuntimeError, ValueError):
        return "could not check", "could not check"

    return version_branch, default_activity


def check_addon_support(
    results: list[Result], target: tuple[int, int]
) -> list[AddonSupport]:
    support = []

    for result in results:
        if not result.pin.name.endswith(" addon"):
            continue

        if result.error:
            support.append(AddonSupport(result.pin.name, "?", "could not check", False))

            continue

        try:
            readme = readme_text(result.pin.repository)
        except RuntimeError:
            support.append(
                AddonSupport(result.pin.name, result.latest, "could not check", False)
            )

            continue

        declared = declared_godot_range(readme, result.latest)
        version_branch, default_activity = describe_activity(result)
        support.append(
            AddonSupport(
                result.pin.name,
                result.latest,
                declared or "not declared",
                bool(declared) and range_covers(declared, target),
                version_branch,
                default_activity,
            )
        )

    return support


def godot_status(
    support: list[AddonSupport],
    target_text: str,
    compat: godot_compat.CompatResult | None,
) -> str:
    """Ready needs every addon declared, or a passing suite, and never a failed or unrun one.

    A compat of None means no suite was expected, as in a local run. A suite that did not
    run is blocking, because Ready on an unrun check fails open.
    """
    blockers = [
        f"{addon.name} ({addon.declared})" for addon in support if not addon.supported
    ]
    status = None if compat is None else compat.status

    if status == "passed" and blockers:
        verdict = (
            "Ready (suite passes; addons do not declare support): "
            f"{', '.join(blockers)}."
        )
    elif status in (None, "passed") and not blockers:
        verdict = f"Ready: every addon supports Godot {target_text}."
    else:
        reasons = []

        if status == "failed":
            reasons.append("the suite fails")

        if status == godot_compat.COULD_NOT_RUN:
            reasons.append("the suite did not run")

        verdict = f"Blocked: {', '.join(reasons + blockers)}."

    if compat is None:
        return verdict

    return f"{verdict} Suite on Godot {target_text}: {godot_compat.describe_result(compat)}."


def render_body(
    results: list[Result],
    support: list[AddonSupport],
    compat: godot_compat.CompatResult | None,
) -> str:
    lines = [
        "These pinned versions are behind upstream and Dependabot does not track them.",
        "",
        "| Name | Ours | Latest | Declared in | Note |",
        "| --- | --- | --- | --- | --- |",
    ]

    for result in results:
        if not (result.behind or result.error):
            continue

        files = ", ".join(f"`{file}`" for file in result.pin.files)

        if result.error:
            lines.append(
                f"| {result.pin.name} | {result.ours} | could not check | {files} | |"
            )

            continue

        note = result.pin.bump_note

        if result.pin.name == "Godot":
            note = f"{godot_status(support, result.latest, compat)} {note}"

        lines.append(
            f"| {result.pin.name} | {result.ours} | {result.latest} | {files} | {note} |"
        )

    if support:
        godot = next(result for result in results if result.pin.name == "Godot")
        lines += [
            "",
            f"Addon support for Godot {godot.latest}, from each addon's upstream README.",
            "The branch columns show upstream activity and never change Ready or Blocked.",
            "",
            "| Addon | Latest | Declared Godot support | Supports | Newest version branch | Default branch |",
            "| --- | --- | --- | --- | --- | --- |",
        ]
        lines += [
            f"| {addon.name} | {addon.latest} | {addon.declared} | {'yes' if addon.supported else 'no'} | {addon.version_branch} | {addon.default_branch_activity} |"
            for addon in support
        ]

    return "\n".join(lines) + "\n"


def find_open_issue() -> int | None:
    listing = gh(
        "issue", "list", "--label", ISSUE_LABEL, "--state", "open",
        "--search", f'"{ISSUE_TITLE}" in:title', "--json", "number,title", "--limit", "50",
    )  # fmt: skip

    for issue in json.loads(listing):
        if issue["title"] == ISSUE_TITLE:
            return issue["number"]

    return None


def publish_issue(body: str) -> None:
    number = find_open_issue()

    if number is None:
        gh(
            "issue",
            "create",
            "--title",
            ISSUE_TITLE,
            "--label",
            ISSUE_LABEL,
            "--body-file",
            "-",
            stdin=body,
        )
        print("Created the version issue.")

        return

    gh("issue", "edit", str(number), "--body-file", "-", stdin=body)
    print(f"Updated issue #{number}.")


def close_issue_if_open() -> None:
    number = find_open_issue()

    if number is None:
        return

    gh(
        "issue",
        "close",
        str(number),
        "--comment",
        "Every tracked version is current again.",
    )
    print(f"Closed issue #{number}.")


def collect_results(root: Path) -> list[Result]:
    return [check_pin(root, pin) for pin in build_pins(root)]


def write_godot_outputs(results: list[Result]) -> None:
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
    results = collect_results(root)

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
        support = check_addon_support(results, parse_version(godot.latest)[:2])

    failures = [result for result in results if result.error]

    if any(result.behind for result in results):
        body = render_body(results, support, compat)

        if dry_run:
            print("\n" + body)
        else:
            publish_issue(body)
    elif not dry_run and not failures:
        close_issue_if_open()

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
