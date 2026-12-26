"""What each bug bot stage may use, and the names the stage scripts share."""

from pathlib import Path

BOT_DIR = Path(__file__).resolve().parents[1]
AGENTS_FILE = "agents.json"
# A stage that stops at its turn or budget cap still has its notes, so only other errors fail the job.
CAP_SUBTYPES = ("error_max_turns", "error_max_budget_usd")
# The agent worked the bug and could not give a valid answer, so the bug counts as tried.
GAVE_UP_SUBTYPES = ("error_max_structured_output_retries",)
# Read, Grep and Glob stay inside the working folders, and the stage has no Bash.
DENIED = ["Read(//proc/**)", "Read(//sys/**)", "Read(//etc/**)"]
STAGES = {
    "root-cause": {
        "agent": "root-cause-analyst",
        "tools": "Read,Grep,Glob,Skill",
        "allowed": ["Skill"],
        "schema": BOT_DIR / "root-cause.schema.json",
    },
}
