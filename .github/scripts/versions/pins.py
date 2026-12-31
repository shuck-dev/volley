"""Read each hand-pinned version from the repository and compare it with upstream."""

import re
import subprocess
from dataclasses import dataclass
from pathlib import Path

from versions import upstream
from versions.version_text import clean_version, parse_version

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


def fetch_latest(pin: Pin) -> str:
    """Return the upstream version as upstream names it, such as 'v9.7.1' or '4.8-stable'."""

    if pin.source == "release":
        return upstream.latest_release(pin.repository)

    if pin.source == "tag":
        return upstream.latest_tag(pin.repository)

    if pin.source == "butler":
        return upstream.latest_butler()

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
                ".github/workflows/bug-bot-fix.yml",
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


def collect_results(root: Path) -> list[Result]:
    return [check_pin(root, pin) for pin in build_pins(root)]
