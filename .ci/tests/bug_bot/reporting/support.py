import json
import os
import sys
import tempfile
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import report
import selection


class ReportRunner:
    """Runs report.main for a report test case."""

    def run_report(
        self,
        dry_run,
        records,
        write_error=None,
        drop=(),
        stage_result="success",
        move_error=None,
        current=None,
        title="Ball sticks",
        run_fields=None,
        pull_request="",
        first_attempt=None,
        second_owed=False,
        open_result="skipped",
        claim_error=None,
        limit_spent=False,
    ):
        """Run report.main in a temporary folder,
        returning its exit code, summary text and document writes.

        A raised error is kept on self.raised and the exit code is None."""

        self.raised = None

        with tempfile.TemporaryDirectory() as folder:
            summary = Path(folder) / "summary.md"
            pick_file = Path(folder) / "pick.json"
            run_file = Path(folder) / "run.json"

            if records:
                pick_file.write_text(
                    json.dumps(
                        {
                            "id": "uuid-1",
                            "identifier": "SH-1",
                            "title": title,
                            "prior_state_id": "state-ready",
                        }
                    )
                )
                run_file.write_text(
                    json.dumps(
                        {
                            "structured_output": {
                                "summary": "Wrong flag.",
                                "reproduction": "Throw twice.",
                                "location": "scripts/ball.gd:42",
                                "headless_reproducible": True,
                                "outcome": "diagnosis",
                            },
                            "subtype": "success",
                            "billable_tokens": 1,
                            "first_turn_usage": {},
                            "partial_text": "",
                            "failed": False,
                            "withheld": False,
                            **(run_fields or {}),
                        }
                    )
                )

            if first_attempt:
                attempt = Path(folder) / "first"
                attempt.mkdir()
                (attempt / "run.json").write_text(json.dumps(first_attempt))
                (attempt / "verdict.txt").write_text("The attempt left no patch.")

            for name in drop:
                (Path(folder) / name).unlink()

            if limit_spent:
                (Path(folder) / "limit-spent").touch()

            environment = {
                "GITHUB_STEP_SUMMARY": str(summary),
                "PICK_FILE": str(pick_file),
                "RUN_FILE": str(run_file),
                "ATTEMPTS_DIR": folder,
                "DRY_RUN": "true" if dry_run else "false",
                "STAGE_RESULT": stage_result,
                "SECOND_OWED": str(second_owed).lower(),
                "OPEN_RESULT": open_result,
                "LINEAR_API_KEY": "key",
                "PULL_REQUEST": pull_request,
                "RUN_URL": "https://example.test/run/1",
                "LIMIT_SPENT_FILE": str(Path(folder) / "limit-spent"),
            }

            with (
                patch.dict(os.environ, environment),
                patch.object(
                    report, "record_broken_run", return_value="counted"
                ) as self.record_broken_run,
                patch.object(report, "clear_broken_runs") as self.clear_broken_runs,
                patch.object(report, "write_document", side_effect=write_error) as write_document,
                patch.object(report, "move_issue", side_effect=move_error) as move_issue,
                patch.object(
                    report,
                    "read_issue",
                    return_value=current or (selection.DISPATCHED_STATE_ID, None),
                ),
                patch.object(report, "clear_claims", side_effect=claim_error) as self.clear_claims,
            ):
                self.move_issue = move_issue

                try:
                    code = report.main()
                except RuntimeError as error:
                    code, self.raised = None, error

            return code, summary.read_text(), write_document
