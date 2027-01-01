"""Run the docs prose checks against known cases and a throwaway git repository."""

import contextlib
import io
import os
import subprocess
import tempfile

from docs_prose.changed_lines import parse_changed_lines
from docs_prose.file_checks import check_file, in_scope


def rules(path, lines, changed=None):
    return {(severity, rule) for severity, _, rule, _ in check_file(path, lines, changed)}


def git_glue_failures(main):
    """Run the staged and base modes against a throwaway repository and return what went wrong."""
    failures = []
    quiet = [
        "-c",
        "core.hooksPath=/dev/null",
        "-c",
        "commit.gpgsign=false",
        "-c",
        "user.name=test",
        "-c",
        "user.email=test@example.com",
    ]
    saved_environment = dict(os.environ)
    saved_directory = os.getcwd()

    def git(*arguments):
        subprocess.run(["git", *quiet, *arguments], check=True, capture_output=True)

    def captured(arguments):
        output = io.StringIO()

        with contextlib.redirect_stdout(output):
            code = main(arguments)

        return code, output.getvalue()

    for key in [key for key in os.environ if key.startswith("GIT_")]:
        del os.environ[key]

    try:
        with tempfile.TemporaryDirectory() as directory:
            os.chdir(directory)
            os.makedirs("docs/spikes")
            git("init", "-q")
            spike = "docs/spikes/2026-12-09-café.md"

            with open("docs/a.md", "w", encoding="utf-8") as handle:
                handle.write("Old text handles it.\n")

            git("add", "docs/a.md")
            git("commit", "-q", "-m", "base")

            with open("docs/a.md", "a", encoding="utf-8") as handle:
                handle.write("New text manages it.\n")

            with open(spike, "w", encoding="utf-8") as handle:
                handle.write("Fine.\nThis spike is meta.\n")

            git("add", "docs/a.md", spike)
            code, staged_output = captured(["--staged", "docs/a.md", spike])
            git("commit", "-q", "-m", "change")
            base_code, base_output = captured(["--base", "HEAD^1"])

            for mode, mode_code, text in (
                ("staged", code, staged_output),
                ("base", base_code, base_output),
            ):
                if mode_code != 1:
                    failures.append(f"{mode} mode exit code")

                if "docs/a.md:2: hidden-effect-verb" not in text or "docs/a.md:1" in text:
                    failures.append(f"{mode} mode changed lines only")

                if (
                    f"{spike}:1: spike-name" not in text
                    or f"{spike}:2: meta-commentary" not in text
                ):
                    failures.append(f"{mode} mode non-ASCII path")

            moved = "docs/spikes/2026-12-01-moved.md"
            git("mv", "docs/a.md", moved)

            with open("docs/a.md", "w", encoding="utf-8") as handle:
                handle.write("A new page.\n")

            git("add", "docs/a.md")
            staged_result = captured(["--staged", "docs/a.md", moved])
            git("commit", "-q", "-m", "move")

            for mode, result in (
                ("staged", staged_result),
                ("base", captured(["--base", "HEAD^1"])),
            ):
                if result != (0, ""):
                    failures.append(
                        f"{mode} mode passes moved text when a new page takes the old path"
                    )
    finally:
        os.chdir(saved_directory)
        os.environ.clear()
        os.environ.update(saved_environment)

    return failures


def self_test(main):
    spike = "docs/spikes/2026-12-08-demo.md"
    good = [
        "# Demo",
        "",
        "## TL;DR",
        "",
        "Ship it.",
        "",
        "## Problem",
        "",
        "## Answer",
        "",
        "## Why",
        "",
        "## Alternatives",
        "",
        "## Open Questions",
    ]
    cases = [
        ("bad spike name", rules("docs/spikes/Demo.md", ["x"]), ("block", "spike-name")),
        (
            "section order",
            rules(
                spike,
                [
                    line.replace("Problem", "Answer", 1) if line == "## Problem" else line
                    for line in good
                ],
            ),
            ("block", "spike-sections"),
        ),
        (
            "missing section",
            rules(spike, [line for line in good if line != "## Why"]),
            ("block", "spike-sections"),
        ),
        ("open questions not last", rules(spike, good + ["## Extra"]), ("block", "spike-sections")),
        (
            "meta-commentary",
            rules("docs/a.md", ["This spike covers it."]),
            ("block", "meta-commentary"),
        ),
        (
            "meta across lines",
            rules("docs/a.md", ["It works", "out well."]),
            ("block", "meta-commentary"),
        ),
        (
            "hidden verb",
            rules("docs/a.md", ["The shop takes care of it."]),
            ("block", "hidden-effect-verb"),
        ),
        ("long sentence", rules("docs/a.md", ["word " * 40 + "end."]), ("warn", "long-sentence")),
        ("sentence at the limit", rules("docs/a.md", ["word " * 39 + "end."]), None),
        (
            "long paragraph",
            rules("docs/a.md", ["One. Two. Three. Four. Five. Six. Seven."]),
            ("warn", "long-paragraph"),
        ),
        (
            "vague quantifier",
            rules("docs/a.md", ["A few balls fall."]),
            ("warn", "vague-quantifier"),
        ),
        ("phrasal verb", rules("docs/a.md", ["We come up with a plan."]), ("warn", "phrasal-verb")),
        ("two semicolons", rules("docs/a.md", ["One; two; three."]), ("warn", "semicolons")),
        (
            "two semicolons changed",
            rules("docs/a.md", ["One; two", "and three; four."], {2}),
            ("warn", "semicolons"),
        ),
        (
            "one semicolon passes",
            rules("docs/a.md", ["One; two &amp; `a;b;c`", "", "| x;y;z |", "", "## a;b;c"]),
            None,
        ),
        ("terms last", rules(spike, good + ["## Terms"]), None),
        (
            "terms before open questions",
            rules(spike, good[:-1] + ["## Terms", "## Open Questions"]),
            ("block", "spike-sections"),
        ),
        (
            "non-ASCII spike name",
            rules("docs/spikes/2026-12-09-café.md", ["x"]),
            ("block", "spike-name"),
        ),
        (
            "changed line flagged",
            rules("docs/a.md", ["Old text handles it.", "New text is fine."], {1}),
            ("block", "hidden-effect-verb"),
        ),
        (
            "text after a short fence",
            rules("docs/a.md", ["````", "```", "inner", "```", "This spike is meta.", "````"]),
            None,
        ),
        (
            "text after a long fence",
            rules("docs/a.md", ["````", "```", "```", "````", "This spike is meta."]),
            ("block", "meta-commentary"),
        ),
    ]
    failures = [
        name for name, found, expected in cases if (expected not in found if expected else found)
    ]
    clean = [
        "`handles` and `explores` stay in code.",
        "",
        "```",
        "This spike handles it.",
        "```",
        "",
        "| handles | some |",
        "",
        "## This section",
        "",
        "[ok](https://x/handles)",
    ]
    legacy = ["Old text handles it.", "New text is fine."]
    old_spike = ["# Old", "## Whatever"]

    if (
        rules(spike, good)
        or rules("docs/a.md", clean)
        or rules("docs/spikes/2026-12-06-old.md", old_spike)
        or rules("docs/spikes/INDEX.md", ["x"])
    ):
        failures.append("allowed files must pass")

    if rules("docs/a.md", legacy, {2}):
        failures.append("unchanged lines must be skipped")

    diff = (
        "diff --git a/docs/a.md b/docs/a.md\n--- a/docs/a.md\n"
        "+++ b/docs/a.md\n@@ -1,0 +2,2 @@\n+++ x\n+b\n@@ -5 +9 @@\n"
    )

    if parse_changed_lines(diff) != {"docs/a.md": {2, 3, 9}}:
        failures.append("diff parsing")

    failures += git_glue_failures(main)

    if in_scope("docs/private/x.md") or not in_scope("docs/ball/x.md"):
        failures.append("scope")

    for name in failures:
        print(f"self-test failed: {name}")

    print("self-test passed" if not failures else f"self-test: {len(failures)} failed")

    return 1 if failures else 0
