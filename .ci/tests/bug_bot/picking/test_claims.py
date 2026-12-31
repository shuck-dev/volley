import sys
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))

import claims
import selection

PULL_REQUEST = {"url": "https://github.com/shuck-dev/volley/pull/9"}


def make_claim(prior_state_id=selection.VAULT_STATE_ID, **overrides):
    issue = {
        "id": "issue-1", "identifier": "SH-1", "state": {"id": selection.DISPATCHED_STATE_ID},
        "assignee": None, "attachments": {"nodes": []}, **overrides,
    }

    return {"id": "claim-1", "metadata": {"prior_state_id": prior_state_id}, "issue": issue}


class ClaimTests(unittest.TestCase):
    def return_stuck(self, claim, move_error=None):
        """Run return_stuck_bugs over one claim, returning its result, the moves and the deleted claims."""

        deleted = []

        def fake_post_graphql(api_key, query, variables):
            if query == claims.DELETE_MUTATION:
                deleted.append(variables["id"])

                return {"attachmentDelete": {"success": True}}

            return {"attachments": {"nodes": [claim]}}

        self.deleted = deleted

        with patch.object(claims, "post_graphql", fake_post_graphql), patch.object(claims, "move_issue", side_effect=move_error) as move_issue:
            returned = claims.return_stuck_bugs("key")

        return returned, [call.args[1:] for call in move_issue.call_args_list]

    def test_stuck_bug_goes_back_to_state_it_was_claimed_from(self) -> None:
        returned, moves = self.return_stuck(make_claim())

        self.assertEqual(returned, ["SH-1"])
        self.assertEqual(moves, [("issue-1", selection.VAULT_STATE_ID)])
        self.assertEqual(self.deleted, ["claim-1"])

    def test_bug_stays_and_loses_claim_when_someone_or_pull_request_has_it(self) -> None:
        cases = {
            "moved by a person": make_claim(state={"id": selection.READY_STATE_ID}),
            "assigned": make_claim(assignee={"id": "someone"}),
            "pull request": make_claim(attachments={"nodes": [PULL_REQUEST]}),
            "unknown prior state": make_claim(prior_state_id="invented"),
        }

        for name, claim in cases.items():
            with self.subTest(name):
                returned, moves = self.return_stuck(claim)

                self.assertEqual((returned, moves), ([], []))
                self.assertEqual(self.deleted, ["claim-1"])

    def test_claim_stays_when_bug_could_not_be_moved(self) -> None:
        with self.assertRaises(RuntimeError):
            self.return_stuck(make_claim(), move_error=RuntimeError("boom"))

        self.assertEqual(self.deleted, [])


if __name__ == "__main__":
    unittest.main()
