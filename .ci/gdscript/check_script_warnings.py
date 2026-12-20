#!/usr/bin/env python3
"""Load every script with Godot and fail on GDScript errors or warnings that project.godot gates as errors."""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GODOT_TIMEOUT_SECONDS = 120
ANSI_COLOUR = re.compile(r"\x1b\[[0-9;]*m")
DIAGNOSTIC = re.compile(
    r"^(SCRIPT ERROR|SCRIPT WARNING):"
    r"|^ERROR: Failed to load script \"res://scripts/"
    r"|^SCRIPT WARNING CHECK FAILED: "
)
LOADER_PATH = Path(__file__).resolve().parent / "project_script_loader.gd"


def strip_colour(text):
    return ANSI_COLOUR.sub("", text)


def diagnostics_in(lines):
    return [line for line in lines if DIAGNOSTIC.match(line)]


def isolated_environment(directory):
    environment = os.environ.copy()
    environment["HOME"] = str(directory)
    environment["XDG_DATA_HOME"] = str(Path(directory) / "data")
    environment["XDG_CONFIG_HOME"] = str(Path(directory) / "config")
    Path(environment["XDG_DATA_HOME"]).mkdir(parents=True, exist_ok=True)
    Path(environment["XDG_CONFIG_HOME"]).mkdir(parents=True, exist_ok=True)

    return environment


def run_godot(godot, loader_path, environment):
    return subprocess.run(
        [godot, "--headless", "--path", str(ROOT), "--script", str(loader_path)],
        capture_output=True,
        text=True,
        check=False,
        timeout=GODOT_TIMEOUT_SECONDS,
        env=environment,
    )


def check():
    godot = shutil.which("godot")

    if godot is None:
        return ["godot is not installed"]

    with tempfile.TemporaryDirectory() as directory:
        loader_path = Path(directory) / "zz_load_project_scripts.gd"
        loader_path.write_text(LOADER_PATH.read_text(encoding="utf-8"), encoding="utf-8")

        try:
            result = run_godot(godot, loader_path, isolated_environment(directory))
        except subprocess.TimeoutExpired:
            return [f"godot timed out after {GODOT_TIMEOUT_SECONDS} seconds"]
        except OSError as problem:
            return [f"godot could not run: {problem}"]

    lines = strip_colour((result.stdout or "") + (result.stderr or "")).splitlines()
    diagnostics = diagnostics_in(lines)

    if diagnostics:
        return diagnostics

    if result.returncode != 0:
        return [f"godot exited with status {result.returncode}"]

    return []


def main():
    output = check()

    if output:
        print("script-warnings: GDScript warnings or errors found", file=sys.stderr)
        print("\n".join(output), file=sys.stderr)

        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
