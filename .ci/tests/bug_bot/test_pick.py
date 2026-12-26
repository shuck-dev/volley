import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

TESTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TESTS))
SCRIPTS = Path(__file__).resolve().parents[3] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "preflight"))

import issue_state
import pick
import selection

from bug_bot.support import make_issue


class PickTests(unittest.TestCase):
    def run_pick(self, dry_run, claim_success=True, issues=None, wanted=""):
        """Run pick.main() over the given candidates and return its exit code.

        The sent claims and whether pick.json was written stay on self.mutations and self.wrote_pick, also when main raises."""

        self.mutations = []
        candidates = issues if issues is not None else [make_issue("SH-7", id="issue-7", title="Ball sticks", description=None)]

        def fake_post_graphql(api_key, query, variables):
            if query == issue_state.MOVE_MUTATION:
                self.mutations.append(variables)

                return {"issueUpdate": {"success": claim_success}}

            return {"issues": {"pageInfo": {"hasNextPage": False, "endCursor": None}, "nodes": candidates}}

        with tempfile.TemporaryDirectory() as folder:
            pick_file = Path(folder) / "pick.json"
            environment = {
                "DRY_RUN": "true" if dry_run else "false",
                "LINEAR_API_KEY": "key",
                "ISSUE": wanted,
                "PICK_FILE": str(pick_file),
                "GITHUB_OUTPUT": str(Path(folder) / "output"),
            }

            try:
                with patch.dict(os.environ, environment), patch.object(pick, "post_graphql", fake_post_graphql), patch.object(issue_state, "post_graphql", fake_post_graphql):
                    return pick.main()
            finally:
                self.wrote_pick = pick_file.exists()
                self.pick_record = json.loads(pick_file.read_text()) if self.wrote_pick else None

    def test_a_real_run_claims_the_picked_issue_as_dispatched(self) -> None:
        code = self.run_pick(dry_run=False)

        self.assertEqual(code, 0)
        self.assertEqual(self.mutations, [{"id": "issue-7", "stateId": selection.DISPATCHED_STATE_ID}])
        self.assertTrue(self.wrote_pick)

    def test_the_pick_records_the_state_to_return_the_bug_to(self) -> None:
        self.run_pick(dry_run=False)

        self.assertEqual(self.pick_record["prior_state_id"], selection.READY_STATE_ID)

    def test_the_claim_goes_to_the_named_issue_not_the_top_candidate(self) -> None:
        issues = [make_issue("SH-1", priority=1, id="issue-1"), make_issue("SH-2", priority=3, id="issue-2")]

        for issue in issues:
            issue.update(title="T", description="")

        self.run_pick(dry_run=False, issues=issues, wanted="sh-2")

        self.assertEqual(self.mutations, [{"id": "issue-2", "stateId": selection.DISPATCHED_STATE_ID}])

    def test_a_dry_run_sends_no_mutation(self) -> None:
        code = self.run_pick(dry_run=True)

        self.assertEqual(code, 0)
        self.assertEqual(self.mutations, [])
        self.assertTrue(self.wrote_pick)

    def test_no_candidates_sends_no_mutation(self) -> None:
        code = self.run_pick(dry_run=False, issues=[])

        self.assertEqual(code, 0)
        self.assertEqual(self.mutations, [])
        self.assertFalse(self.wrote_pick)

    def test_an_unsuccessful_claim_raises_and_writes_no_pick(self) -> None:
        with self.assertRaises(RuntimeError):
            self.run_pick(dry_run=False, claim_success=False)

        self.assertEqual(len(self.mutations), 1)
        self.assertFalse(self.wrote_pick)

    def test_a_named_bug_holding_a_bot_document_is_not_taken(self) -> None:
        tried = make_issue("SH-7", documents={"nodes": [{"id": "document-1"}]})

        code = self.run_pick(dry_run=False, issues=[tried], wanted="SH-7")

        self.assertEqual(code, 0)
        self.assertEqual(self.mutations, [])
        self.assertFalse(self.wrote_pick)

    def test_the_query_asks_only_for_the_bot_s_documents(self) -> None:
        sent = []

        def fake_post_graphql(api_key, query, variables):
            sent.append((query, variables))

            return {"issues": {"pageInfo": {"hasNextPage": False, "endCursor": None}, "nodes": []}}

        with patch.object(pick, "post_graphql", fake_post_graphql):
            pick.find_candidates("key")

        query, variables = sent[0]
        self.assertIn("documents(first: 1, filter: { title: { endsWith: $botDocumentSuffix } })", query)
        self.assertEqual(variables["botDocumentSuffix"], selection.BOT_DOCUMENT_SUFFIX)

    def test_candidates_are_gathered_from_every_page(self) -> None:
        pages = [
            {"pageInfo": {"hasNextPage": True, "endCursor": "next"}, "nodes": [make_issue("SH-2")]},
            {"pageInfo": {"hasNextPage": False, "endCursor": None}, "nodes": [make_issue("SH-1", priority=1)]},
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
