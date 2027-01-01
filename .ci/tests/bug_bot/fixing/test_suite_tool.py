import contextlib
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "fixing"))

import code_rules
import patch
import stages
import suite_server

SERVER = SCRIPTS / "fixing" / "suite_server.py"
TOKEN = "invented-claude-value"
# Stands in for the sandbox, recording what it was given and proving the fix.
FAKE_SANDBOX = """
cp "$1/fix.patch" "$RECORDS/seen.patch"
cat "$GITHUB_WORKSPACE/scripts/kept.gd" > "$RECORDS/seen_checkout.txt"
env > "$RECORDS/sandbox_environment.txt"
echo "Proven." > "$2"
"""
# Stands in for lefthook, and finds a broken rule in what is staged.
FAKE_LEFTHOOK = """#!/usr/bin/env bash
env > "$RECORDS/lefthook_environment.txt"
git diff --cached --name-only > "$RECORDS/staged.txt"
echo "│  gut (skip) name"
echo "scripts/kept.gd:1: spell out btn"
echo "exit status 1"
echo "✗ full-words (0.02 seconds)"
exit 1
"""


class ServerTests(unittest.TestCase):
    def call(self, server, **arguments):
        request = {"method": "tools/call", "params": {"name": "run_tests", "arguments": arguments}}

        return server.answer(request)["content"][0]["text"]

    def test_server_speaks_protocol_over_its_streams(self) -> None:
        requests = [
            {"id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18"}},
            {"method": "notifications/initialized"},
            {"id": 2, "method": "tools/list"},
            {"id": 3, "method": "resources/list"},
        ]
        completed = subprocess.run(
            [sys.executable, str(SERVER), "/"],
            input="".join(f"{json.dumps(request)}\n" for request in requests),
            check=True,
            capture_output=True,
            text=True,
        )
        replies = [json.loads(line) for line in completed.stdout.splitlines()]

        self.assertEqual([reply["id"] for reply in replies], [1, 2, 3])
        self.assertEqual(replies[0]["result"]["protocolVersion"], "2025-06-18")
        names = [
            f"mcp__{stages.SERVER_NAME}__{tool['name']}" for tool in replies[1]["result"]["tools"]
        ]
        self.assertEqual(names, [stages.RUN_TESTS_TOOL])
        self.assertIn("error", replies[2])

    def test_nothing_runs_when_test_name_is_not_plain(self) -> None:
        with mock.patch.object(suite_server, "prove_edits") as prove_edits:
            for name in ("test_a; rm -r /", "../test_a", "", None):
                with self.subTest(name):
                    self.assertIn(
                        "must be the name",
                        self.call(suite_server.SuiteServer(), proof_test_name=name),
                    )

        prove_edits.assert_not_called()

    def test_runs_stop_at_limit(self) -> None:
        server = suite_server.SuiteServer()

        with mock.patch.object(suite_server, "prove_edits", return_value="Proven.") as prove_edits:
            answers = [
                self.call(server, proof_test_name="test_a")
                for _ in range(suite_server.MAX_RUNS + 1)
            ]

        self.assertEqual(prove_edits.call_count, suite_server.MAX_RUNS)
        self.assertTrue(answers[0].startswith("Proven."))
        self.assertIn("runs are used", answers[-1])


class ProveEditsTests(unittest.TestCase):
    def setUp(self) -> None:
        # A commit hook's GIT_DIR and index would point these commands at the real repository.
        clean = {name: value for name, value in os.environ.items() if not name.startswith("GIT_")}
        workspace = self.enterContext(tempfile.TemporaryDirectory())
        self.records = Path(self.enterContext(tempfile.TemporaryDirectory()))
        tools = self.records / "bin"
        tools.mkdir()
        (tools / "lefthook").write_text(FAKE_LEFTHOOK)
        (tools / "lefthook").chmod(0o755)
        (self.records / "sandbox.sh").write_text(FAKE_SANDBOX)
        settings = {
            "PATH": f"{tools}:{os.environ['PATH']}",
            "RECORDS": str(self.records),
            "CLAUDE_CODE_OAUTH_TOKEN": TOKEN,
        }
        self.enterContext(mock.patch.dict(os.environ, {**clean, **settings}, clear=True))
        self.enterContext(contextlib.chdir(workspace))
        self.enterContext(mock.patch.object(suite_server, "SANDBOX", self.records / "sandbox.sh"))

        for editable in patch.EDITABLE_FOLDERS:
            Path(editable).mkdir(parents=True)
            (Path(editable) / "kept.gd").write_text("before\n")

        patch.git("init", "--quiet")
        patch.git("add", "--all")
        patch.git(
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.test",
            "commit",
            "--quiet",
            "--message",
            "start",
        )
        Path("scripts/kept.gd").write_text("after\n")

    def test_edits_are_proven_and_checked_on_clean_copy_without_secrets(self) -> None:
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")

        answer = suite_server.prove_edits("test_a")

        self.assertEqual(
            answer,
            "Proven.\n\nThe fix breaks these code rules.\n\nscripts/kept.gd:1: spell out btn",
        )
        self.assertIn("+after", (self.records / "seen.patch").read_text())
        self.assertEqual((self.records / "seen_checkout.txt").read_text(), "before\n")
        self.assertEqual((self.records / "staged.txt").read_text(), "scripts/kept.gd\n")
        self.assertEqual(Path("scripts/kept.gd").read_text(), "after\n")

        for environment in ("sandbox_environment.txt", "lefthook_environment.txt"):
            self.assertNotIn(TOKEN, (self.records / environment).read_text())

    def test_nothing_runs_when_patch_would_be_refused(self) -> None:
        self.assertIn("it holds no proof test", suite_server.prove_edits("test_a"))
        self.assertFalse((self.records / "seen.patch").exists())

    def test_broken_container_is_not_blamed_on_edits(self) -> None:
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")
        (self.records / "sandbox.sh").write_text("exit 1\n")

        self.assertIn("says nothing about your edits", suite_server.prove_edits("test_a"))

    def test_server_outlives_run_that_breaks(self) -> None:
        with mock.patch.object(
            suite_server, "prove_edits", side_effect=subprocess.CalledProcessError(1, "git")
        ):
            answer = suite_server.SuiteServer().run_tests({"proof_test_name": "test_a"})

        self.assertIn("says nothing about your edits", answer)
        self.assertIn("Runs left", answer)

    def test_checks_that_start_godot_are_left_out(self) -> None:
        Path(patch.PROOF_TEST).write_text("extends GutTest\n")
        suite_server.prove_edits("test_a")

        environment = (self.records / "lefthook_environment.txt").read_text()
        left_out = next(
            line for line in environment.splitlines() if line.startswith("LEFTHOOK_EXCLUDE=")
        )
        self.assertTrue({"gut", "script-warnings"} <= set(left_out.partition("=")[2].split(",")))


class ReadableTests(unittest.TestCase):
    def test_lefthook_lines_are_dropped_and_findings_kept(self) -> None:
        output = (
            "│  gut (skip) name\nscripts/a.gd:3: add a blank line "
            "above: if x:\n\nexit status 1│  ruff (skip) no files\n"
            "  ────────\nsummary: (done in 0.85 seconds)\n"
            "✓ gdlint (0.20 seconds)\n✗ blank-lines (0.02 seconds)\n"
        )

        self.assertEqual(
            code_rules.readable(output), "scripts/a.gd:3: add a blank line above: if x:"
        )


if __name__ == "__main__":
    unittest.main()
