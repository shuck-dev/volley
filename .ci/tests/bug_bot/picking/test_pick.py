import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import issue_state
import pick
import selection

from bug_bot.support import make_issue


class PickTests(unittest.TestCase):
    def run_pick(self, dry_run, claim_success=True, issues=None, wanted="", open_pull_requests=0):
        """Run pick.main() over the given candidates and return its exit code.

        The sent claims and whether pick.json was written stay on
        self.mutations and self.wrote_pick, also when main raises."""

        self.mutations = []
        candidates = (
            issues
            if issues is not None
            else [make_issue("SH-7", id="issue-7", title="Ball sticks", description=None)]
        )

        def fake_post_graphql(api_key, query, variables):
            if query == issue_state.MOVE_MUTATION:
                self.mutations.append(variables)

                return {"issueUpdate": {"success": claim_success}}

            found = candidates

            if query == pick.NAMED_QUERY:
                found = [
                    issue
                    for issue in candidates
                    if issue["identifier"] == f"SH-{variables['number']}"
                ]

            return {
                "issues": {"pageInfo": {"hasNextPage": False, "endCursor": None}, "nodes": found}
            }

        with tempfile.TemporaryDirectory() as folder:
            pick_file = Path(folder) / "pick.json"
            summary = Path(folder) / "summary.md"
            environment = {
                "DRY_RUN": "true" if dry_run else "false",
                "LINEAR_API_KEY": "key",
                "ISSUE": wanted,
                "RUN_URL": "https://example.test/run/1",
                "PICK_FILE": str(pick_file),
                "GITHUB_OUTPUT": str(Path(folder) / "output"),
                "GITHUB_STEP_SUMMARY": str(summary),
            }

            try:
                with (
                    patch.dict(os.environ, environment),
                    patch.object(pick, "post_graphql", fake_post_graphql),
                    patch.object(issue_state, "post_graphql", fake_post_graphql),
                    patch.object(
                        pick, "count_open_bug_pull_requests", return_value=open_pull_requests
                    ),
                    patch.object(
                        pick, "return_stuck_bugs", return_value=[]
                    ) as self.return_stuck_bugs,
                    patch.object(pick, "mark_claimed") as self.mark_claimed,
                ):
                    return pick.main()
            finally:
                self.wrote_pick = pick_file.exists()
                self.pick_record = json.loads(pick_file.read_text()) if self.wrote_pick else None
                self.summary = summary.read_text() if summary.exists() else ""

    def test_real_run_claims_picked_issue_as_dispatched(self) -> None:
        code = self.run_pick(dry_run=False)

        self.assertEqual(code, 0)
        self.assertEqual(
            self.mutations, [{"id": "issue-7", "stateId": selection.DISPATCHED_STATE_ID}]
        )
        self.assertTrue(self.wrote_pick)

    def test_pick_records_prior_state_of_bug(self) -> None:
        self.run_pick(dry_run=False)

        self.assertEqual(self.pick_record["prior_state_id"], selection.READY_STATE_ID)

    def test_claim_goes_to_named_issue_rather_than_top_candidate(self) -> None:
        issues = [
            make_issue("SH-1", priority=1, id="issue-1"),
            make_issue("SH-2", priority=3, id="issue-2"),
        ]

        for issue in issues:
            issue.update(title="T", description="")

        self.run_pick(dry_run=False, issues=issues, wanted="sh-2")

        self.assertEqual(
            self.mutations, [{"id": "issue-2", "stateId": selection.DISPATCHED_STATE_ID}]
        )

    def test_dry_run_sends_no_mutation(self) -> None:
        code = self.run_pick(dry_run=True)

        self.assertEqual(code, 0)
        self.assertEqual(self.mutations, [])
        self.return_stuck_bugs.assert_not_called()
        self.mark_claimed.assert_not_called()
        self.assertTrue(self.wrote_pick)

    def test_real_run_returns_stuck_bugs_and_marks_its_own(self) -> None:
        self.run_pick(dry_run=False)

        self.return_stuck_bugs.assert_called_once_with("key")
        self.assertEqual(self.mark_claimed.call_args.args[1]["id"], "issue-7")

    def test_bug_is_not_moved_when_it_cannot_be_marked(self) -> None:
        with (
            patch.object(
                pick,
                "find_candidates",
                return_value=[make_issue("SH-7", id="issue-7", title="T", description="")],
            ),
            patch.object(pick, "return_stuck_bugs", return_value=[]),
            patch.object(pick, "count_open_bug_pull_requests", return_value=0),
            patch.object(pick, "mark_claimed", side_effect=RuntimeError("boom")),
            patch.object(pick, "move_issue") as move_issue,
            patch.dict(
                os.environ,
                {
                    "DRY_RUN": "false",
                    "LINEAR_API_KEY": "key",
                    "ISSUE": "",
                    "RUN_URL": "https://example.test/run/1",
                },
            ),
            self.assertRaises(RuntimeError),
        ):
            pick.main()

        move_issue.assert_not_called()

    def test_pick_sends_no_mutation_when_there_are_no_candidates(self) -> None:
        code = self.run_pick(dry_run=False, issues=[])

        self.assertEqual(code, 0)
        self.assertEqual(self.mutations, [])
        self.assertFalse(self.wrote_pick)

    def test_bot_takes_no_bug_when_five_bug_pull_requests_are_open(self) -> None:
        for wanted, expected_code in (("", 0), ("SH-7", 1)):
            with self.subTest(wanted or "next bug"):
                code = self.run_pick(dry_run=False, wanted=wanted, open_pull_requests=5)

                self.assertEqual(code, expected_code)
                self.assertEqual(self.mutations, [])
                self.assertFalse(self.wrote_pick)
                self.assertIn("5 bug pull requests are already open", self.summary)

    def test_bot_takes_bug_when_four_bug_pull_requests_are_open(self) -> None:
        self.run_pick(dry_run=False, open_pull_requests=4)

        self.assertTrue(self.wrote_pick)

    def test_unsuccessful_claim_raises_and_writes_no_pick(self) -> None:
        with self.assertRaises(RuntimeError):
            self.run_pick(dry_run=False, claim_success=False)

        self.assertEqual(len(self.mutations), 1)
        self.assertFalse(self.wrote_pick)

    def test_refused_named_bug_fails_and_reports_broken_rule(self) -> None:
        cases = {
            "delete the document to allow a retry": {
                "documents": {"nodes": [{"id": "document-1"}]}
            },
            "is not in Ready or the Vault": {"state": {"id": selection.DISPATCHED_STATE_ID}},
            "has an assignee": {"assignee": {"id": "someone"}},
            "has no `bug` label in the `tech` group": {"labels": {"nodes": []}},
            "has a linked pull request": {
                "attachments": {"nodes": [{"url": "https://github.com/shuck-dev/volley/pull/9"}]}
            },
        }

        for reason, overrides in cases.items():
            with self.subTest(reason):
                code = self.run_pick(
                    dry_run=False, issues=[make_issue("SH-7", **overrides)], wanted="SH-7"
                )

                self.assertEqual(code, 1)
                self.assertEqual(self.mutations, [])
                self.assertFalse(self.wrote_pick)
                self.assertIn("No bug taken: SH-7", self.summary)
                self.assertIn(reason, self.summary)

    def test_named_bug_breaking_two_rules_reports_both(self) -> None:
        issue = make_issue(
            "SH-7", assignee={"id": "someone"}, documents={"nodes": [{"id": "document-1"}]}
        )

        self.run_pick(dry_run=True, issues=[issue], wanted="SH-7")

        self.assertIn("has an assignee", self.summary)
        self.assertIn("holds a bug bot document", self.summary)

    def test_named_issue_that_does_not_exist_fails(self) -> None:
        code = self.run_pick(dry_run=False, issues=[], wanted="SH-99")

        self.assertEqual(code, 1)
        self.assertIn("SH-99 matches no SH issue.", self.summary)

    def test_malformed_issue_input_fails_and_is_not_echoed(self) -> None:
        code = self.run_pick(dry_run=False, wanted="::error::x")

        self.assertEqual(code, 1)
        self.assertNotIn("::", self.summary)
        self.assertEqual(self.mutations, [])

    def test_pick_with_no_named_issue_passes_when_no_bug_is_eligible(self) -> None:
        code = self.run_pick(dry_run=False, issues=[])

        self.assertEqual(code, 0)
        self.assertIn("No bug taken: no eligible bug.", self.summary)

    def test_query_asks_only_for_bot_documents(self) -> None:
        sent = []

        def fake_post_graphql(api_key, query, variables):
            sent.append((query, variables))

            return {"issues": {"pageInfo": {"hasNextPage": False, "endCursor": None}, "nodes": []}}

        with patch.object(pick, "post_graphql", fake_post_graphql):
            pick.find_candidates("key")

        query, variables = sent[0]
        self.assertIn(
            "documents(first: 1, filter: { title: { endsWith: $botDocumentSuffix } })", query
        )
        self.assertEqual(variables["botDocumentSuffix"], selection.BOT_DOCUMENT_SUFFIX)

    def test_candidates_are_gathered_from_every_page(self) -> None:
        pages = [
            {"pageInfo": {"hasNextPage": True, "endCursor": "next"}, "nodes": [make_issue("SH-2")]},
            {
                "pageInfo": {"hasNextPage": False, "endCursor": None},
                "nodes": [make_issue("SH-1", priority=1)],
            },
        ]
        cursors = []

        def fake_post_graphql(api_key, query, variables):
            cursors.append(variables["after"])

            return {"issues": pages[len(cursors) - 1]}

        with patch.object(pick, "post_graphql", fake_post_graphql):
            ordered = pick.find_candidates("key")

        self.assertEqual([issue["identifier"] for issue in ordered], ["SH-1", "SH-2"])
        self.assertEqual(cursors, [None, "next"])


if __name__ == "__main__":
    unittest.main()
