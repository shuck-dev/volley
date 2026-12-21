"""Read whether each addon declares support for a newer Godot, and how active its upstream is."""

import re
from dataclasses import dataclass

from versions import upstream
from versions.pins import Result

# Branch names such as godot_4_7, godot-4.8 or 4.8, but not godot-4 (no minor).
VERSION_BRANCH_PATTERN = re.compile(r"^(?:godot[_-]?)?([0-9]+)[_.-]([0-9]+)$", re.ASCII)
README_ROW_VERSION = re.compile(r"\[([0-9]+(?:\.[0-9]+)+)\]", re.ASCII)
MAJOR_MINOR = re.compile(r"([0-9]+)\.([0-9]+)", re.ASCII)


@dataclass
class AddonSupport:
    name: str
    latest: str
    declared: str
    supported: bool
    version_branch: str = "could not check"
    default_branch_activity: str = "could not check"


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
    count = upstream.commits_since(repository, result.latest_reference, branch)
    date = upstream.head_commit_date(repository, branch)

    if not re.match(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}", date, re.ASCII):
        raise RuntimeError(f"unexpected commit date {date!r}")

    return f"{count} commits since {result.latest}, last commit {date[:10]}"


def describe_activity(result: Result) -> tuple[str, str]:
    """Return the newest version branch cell and the default branch cell, informational only."""
    repository = result.pin.repository

    try:
        branch = newest_version_branch(upstream.branch_names(repository))
        version_branch = "none"

        if branch:
            version_branch = (
                f"`{branch}`: {describe_commits(repository, result, branch)}"
            )

        default_activity = describe_commits(
            repository, result, upstream.default_branch(repository)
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
            readme = upstream.readme_text(result.pin.repository)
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
