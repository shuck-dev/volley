#!/usr/bin/env python3
"""Give the fix agent one tool, which proves its edits in the sealed container that the prove job uses.
Usage: suite_server.py <workspace>. It speaks MCP over stdin and stdout, so the agent needs no shell."""

import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from code_rules import broken_rules
from patch import collect_edits, refusal_reasons
from secret_check import CANARY, clean_environment, redact

SANDBOX = Path(__file__).resolve().parent / "sandbox.sh"
MAX_RUNS = 8
TEST_NAME = re.compile(r"test_[a-z0-9_]+")
TOOL = {
    "name": "run_tests",
    "description": (
        "Run the whole suite on your edits as they stand: with the proof test alone, with the fix added, and with the "
        "fix taken out again. It says whether the fix is proven, or which tests failed and why. "
        f"It also lists any code rule the fix breaks, and formatting is done for you. You have {MAX_RUNS} runs."
    ),
    "inputSchema": {
        "type": "object",
        "required": ["proof_test_name"],
        "properties": {
            "proof_test_name": {"type": "string", "description": "name of the one test function in the proof script"}
        },
    },
}


def prove_edits(proof_test_name):
    """Prove the workspace's edits on a clean copy of its last commit, and return the verdict."""

    paths, patch_text, _ = collect_edits()
    reasons = refusal_reasons(paths, patch_text)

    if reasons:
        return f"The patch would be refused: {', and '.join(reasons)}."

    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        fix, checkout, verdict_file = root / "fix", root / "checkout", root / "proof.txt"
        fix.mkdir()
        (fix / "fix.patch").write_text(patch_text)
        (fix / "run.json").write_text(json.dumps({"structured_output": {"proof_test_name": proof_test_name}}))

        # The art stays as pointers, as it does in the prove job's checkout.
        subprocess.run(
            ["git", "clone", "--quiet", str(Path.cwd()), str(checkout)],
            check=True, capture_output=True, env=clean_environment(GIT_LFS_SKIP_SMUDGE="1"),
        )
        completed = subprocess.run(
            ["bash", str(SANDBOX), str(fix), str(verdict_file)],
            check=False, capture_output=True, text=True,
            env=clean_environment(
                RUNNER_TEMP=folder, GITHUB_WORKSPACE=str(checkout),
                GITHUB_OUTPUT=str(root / "output.txt"), GITHUB_STEP_SUMMARY=str(root / "summary.md"),
            ),
        )

        if completed.returncode != 0 or not verdict_file.exists():
            return "The container broke, so this run says nothing about your edits."

        rules = broken_rules(checkout, fix / "fix.patch")
        parts = [verdict_file.read_text(errors="replace").strip()]
        parts.append(f"The fix breaks these code rules.\n\n{rules}" if rules else "The fix breaks no code rule.")

        return redact("\n\n".join(parts), CANARY)


class SuiteServer:
    """Answers the agent's requests, counting its runs."""

    def __init__(self):
        self.runs = 0

    def run_tests(self, arguments):
        name = arguments.get("proof_test_name")

        if not isinstance(name, str) or not TEST_NAME.fullmatch(name):
            return "proof_test_name must be the name of one test function, such as test_ball_rests_on_floor."

        if self.runs >= MAX_RUNS:
            return f"All {MAX_RUNS} runs are used. Answer with what you know."

        self.runs += 1

        return f"{prove_edits(name)}\n\nRuns left: {MAX_RUNS - self.runs}."

    def answer(self, request):
        """Return the result for a request, or None for a method the server does not have."""

        method = request["method"]

        if method == "initialize":
            return {
                "protocolVersion": request["params"]["protocolVersion"],
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "suite", "version": "1"},
            }

        if method == "ping":
            return {}

        if method == "tools/list":
            return {"tools": [TOOL]}

        if method == "tools/call" and request["params"]["name"] == TOOL["name"]:
            text = self.run_tests(request["params"].get("arguments") or {})

            return {"content": [{"type": "text", "text": text}]}

        return None


def main():
    os.chdir(sys.argv[1])
    server = SuiteServer()

    for line in sys.stdin:
        request = json.loads(line)

        # A notification carries no id and wants no answer.
        if "id" not in request:
            continue

        result = server.answer(request)
        reply = {"result": result} if result is not None else {"error": {"code": -32601, "message": "Unknown method"}}
        print(json.dumps({"jsonrpc": "2.0", "id": request["id"], **reply}), flush=True)

    return 0


if __name__ == "__main__":
    sys.exit(main())
