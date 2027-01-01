"""What each bug bot stage may use, and the names the stage scripts share."""

from pathlib import Path

BOT_DIR = Path(__file__).resolve().parents[1]
AGENTS_FILE = "agents.json"
TIMED_OUT = "timed_out"
STALLED = "stalled"
# A stage that stops at its turn, budget or time cap still has its notes, so only other errors fail the job.
CAP_SUBTYPES = ("error_max_turns", "error_max_budget_usd", TIMED_OUT)
# The agent worked the bug and could not give a valid answer, so the bug counts as tried.
GAVE_UP_SUBTYPES = ("error_max_structured_output_retries",)
# Read, Grep and Glob stay inside the working folders, and no stage has Bash.
DENIED = ["Read(//proc/**)", "Read(//sys/**)", "Read(//etc/**)"]
TEST_FOLDER = "tests"
# The test hooks and helpers stay out, since a patch that changed them could make any test pass.
EDITABLE_FOLDERS = (
    "scripts",
    "scenes",
    "resources",
    f"{TEST_FOLDER}/unit",
    f"{TEST_FOLDER}/integration",
)
# The one test that shows the bug, kept out of the pull request so it can cover a fringe case.
PROOF_TEST = f"{TEST_FOLDER}/integration/test_zz_bug_proof.gd"
# Developers run these scripts on their own machines, and no player meets them.
PROTECTED_FOLDERS = ("scripts/dev",)
# The one tool of suite_server.py, named as Claude Code names a server's tools.
SERVER_NAME = "suite"
RUN_TESTS_TOOL = f"mcp__{SERVER_NAME}__run_tests"
STAGES = {
    "root-cause": {
        "agent": "root-cause-analyst",
        "tools": "Read,Grep,Glob,Skill",
        "allowed": ["Skill"],
        "editable": (),
        "schema": BOT_DIR / "root-cause.schema.json",
    },
    "fix": {
        "agent": "bug-fixer",
        "tools": "Read,Grep,Glob,Skill,Edit,Write",
        "allowed": ["Skill", RUN_TESTS_TOOL],
        "server": BOT_DIR / "scripts" / "fixing" / "suite_server.py",
        "server_tools": [RUN_TESTS_TOOL],
        "editable": EDITABLE_FOLDERS,
        "schema": BOT_DIR / "fix.schema.json",
    },
}
