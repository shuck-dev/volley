import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SANDBOX = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts" / "fixing" / "sandbox.sh"
# Stands in for docker, recording its arguments and acting out the proof the test asks for.
FAKE_DOCKER = """#!/usr/bin/env bash
echo "$*" >> "$RECORDS/docker.txt"
case "$1" in
	run) eval "$PROOF" ;;
	container) exit "$LEFTOVER" ;;
esac
"""


class SandboxTests(unittest.TestCase):
    def run_sandbox(self, proof, leftover=1):
        """Run sandbox.sh over a stubbed docker, returning its exit code, its output line and the verdict it left."""

        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)

            for name in ("bin", "game", "fix", "runner"):
                (root / name).mkdir()

            for name, script in {"docker": FAKE_DOCKER, "godot": "#!/bin/sh\n"}.items():
                (root / "bin" / name).write_text(script)
                (root / "bin" / name).chmod(0o755)

            (root / "private.txt").write_text("a file on the runner")
            output, verdict = root / "output.txt", root / "proof" / "proof.txt"
            environment = {
                "PATH": f"{root / 'bin'}:{os.environ['PATH']}", "RECORDS": folder, "PROOF": proof, "LEFTOVER": str(leftover),
                "RUNNER_TEMP": str(root / "runner"), "GITHUB_WORKSPACE": str(root / "game"),
                "GITHUB_OUTPUT": str(output), "GITHUB_STEP_SUMMARY": str(root / "summary.md"),
            }
            completed = subprocess.run(
                ["bash", str(SANDBOX), str(root / "fix"), str(verdict)],
                check=False, capture_output=True, text=True, env=environment,
            )
            self.docker = (root / "docker.txt").read_text()

            return (
                completed.returncode,
                output.read_text().strip() if output.exists() else "",
                verdict.read_text() if verdict.exists() else "",
            )

    def test_verdict_and_exit_code_of_proof_are_passed_on(self) -> None:
        write = 'echo "{text}" > "$RUNNER_TEMP/sandbox/verdict.txt"; exit {code}'

        self.assertEqual(self.run_sandbox(write.format(text="Proven.", code=0)), (0, "proven=true", "Proven.\n"))
        self.assertEqual(self.run_sandbox(write.format(text="Proven.", code=1)), (0, "proven=false", "Proven.\n"))

    def test_container_has_no_network_and_is_removed_before_verdict_is_read(self) -> None:
        self.run_sandbox("exit 1")

        commands = [line for line in self.docker.splitlines() if not line.startswith("pull")]
        self.assertIn("--network none", commands[0])
        self.assertIn("--cap-drop ALL", commands[0])
        self.assertTrue(commands[1].startswith("rm --force"))

    def test_verdict_that_links_to_runner_file_is_not_read(self) -> None:
        code, output, verdict = self.run_sandbox('ln -s "$RECORDS/private.txt" "$RUNNER_TEMP/sandbox/verdict.txt"; exit 1')

        self.assertEqual((code, output), (0, "proven=false"))
        self.assertNotIn("a file on the runner", verdict)

    def test_job_fails_when_container_cannot_start_or_outlives_proof(self) -> None:
        for name, options in {"cannot start": {"proof": "exit 125"}, "still running": {"proof": "exit 0", "leftover": 0}}.items():
            with self.subTest(name):
                code, output, _ = self.run_sandbox(**options)

                self.assertEqual((code, output), (1, ""))


if __name__ == "__main__":
    unittest.main()
