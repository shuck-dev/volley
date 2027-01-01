import contextlib
import io
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

SCRIPTS = Path(__file__).resolve().parents[4] / ".github" / "bug-bot" / "scripts"
sys.path.insert(0, str(SCRIPTS))
sys.path.insert(0, str(SCRIPTS / "claiming"))
sys.path.insert(0, str(SCRIPTS.parents[1] / "scripts" / "clients"))

import claims
import issue_state
import selection

PULL_REQUEST = {"url": "https://github.com/shuck-dev/volley/pull/9"}
RUN_URL = f"{selection.RUN_ADDRESS_START}1"


def move(created_at, state_id=selection.DISPATCHED_STATE_ID):
    return {"createdAt": created_at, "toState": {"id": state_id}}


EARLIER_MOVE = move("2026-01-01T11:00:00.000Z", selection.VAULT_STATE_ID)
BOT_MOVE = move("2026-01-01T12:00:01.000Z")
EDIT = {"createdAt": "2026-01-01T13:00:00.000Z", "toState": None}


def make_claim(
    number=1,
    url=RUN_URL,
    prior_state_id=selection.VAULT_STATE_ID,
    history=(EDIT, BOT_MOVE, EARLIER_MOVE),
    **overrides,
):
    issue = {
        "id": f"issue-{number}",
        "identifier": f"SH-{number}",
        "state": {"id": selection.DISPATCHED_STATE_ID},
        "assignee": None,
        "attachments": {"nodes": []},
        "history": {"nodes": list(history)},
        "documents": {"nodes": []},
        **overrides,
    }

    return {
        "id": f"claim-{number}",
        "url": url,
        "createdAt": "2026-01-01T12:00:00.000Z",
        "metadata": {"prior_state_id": prior_state_id},
        "issue": issue,
    }


class ClaimTests(unittest.TestCase):
    def setUp(self) -> None:
        self.sent = []

    def run_over(self, found, action, move_error=None):
        """Run an action over the given attachments, returning its result and the moves it made."""

        def fake_post_graphql(api_key, query, variables):
            if query == claims.CLAIMS_QUERY:
                return {"attachments": {"nodes": found}}

            self.sent.append(variables)

            return {"attachmentDelete": {"success": True}, "attachmentCreate": {"success": True}}

        with (
            patch.object(claims, "post_graphql", fake_post_graphql),
            patch.object(issue_state, "post_graphql", fake_post_graphql),
            patch.object(claims, "move_issue", side_effect=move_error) as move_issue,
            patch.object(
                claims, "record_broken_run", return_value="counted"
            ) as self.record_broken_run,
            contextlib.redirect_stdout(io.StringIO()) as output,
        ):
            result = action()

        self.output = output.getvalue()

        return result, [call.args[1:] for call in move_issue.call_args_list]

    def return_stuck(self, *found, move_error=None):
        return self.run_over(list(found), lambda: claims.return_stuck_bugs("key"), move_error)

    def test_claim_holds_run_and_state_to_return_to(self) -> None:
        issue = {"id": "issue-1", "identifier": "SH-1", "state": {"id": selection.VAULT_STATE_ID}}

        self.run_over([], lambda: claims.mark_claimed("key", issue, RUN_URL))

        fields = self.sent[0]["input"]
        self.assertEqual((fields["issueId"], fields["url"]), ("issue-1", RUN_URL))
        self.assertTrue(claims.is_claim(fields))
        self.assertEqual(fields["metadata"], {"prior_state_id": selection.VAULT_STATE_ID})

    def test_stuck_bug_goes_back_to_state_it_was_claimed_from(self) -> None:
        returned, moves = self.return_stuck(make_claim())

        self.assertEqual(returned, ["SH-1"])
        self.assertEqual(moves, [("issue-1", selection.VAULT_STATE_ID)])
        self.assertEqual(self.sent, [{"id": "claim-1"}])

    def test_stuck_bug_counts_broken_run_of_its_claim(self) -> None:
        self.return_stuck(make_claim())

        self.record_broken_run.assert_called_once_with("key", "issue-1", "SH-1", RUN_URL)

    def test_no_broken_run_is_counted_when_bug_is_finished_with_or_taken(self) -> None:
        cases = {
            "holds document": make_claim(documents={"nodes": [{"id": "document-1"}]}),
            "assigned": make_claim(assignee={"id": "someone"}),
        }

        for name, claim in cases.items():
            with self.subTest(name):
                self.return_stuck(claim)

                self.record_broken_run.assert_not_called()

    def test_stuck_bug_goes_back_when_history_folded_bot_move_into_earlier_one(self) -> None:
        returned, _ = self.return_stuck(make_claim(history=(EDIT, EARLIER_MOVE)))

        self.assertEqual(returned, ["SH-1"])

    def test_bug_stays_and_loses_claim_when_someone_or_pull_request_has_it(self) -> None:
        away = move("2026-01-01T12:30:00.000Z", selection.READY_STATE_ID)
        back = move("2026-01-01T12:40:00.000Z")
        cases = {
            "moved away": make_claim(state={"id": selection.READY_STATE_ID}),
            "moved away and back": make_claim(history=(back, away, BOT_MOVE)),
            "moved by a person after the bot broke before its move": make_claim(
                history=(back, EARLIER_MOVE)
            ),
            "assigned": make_claim(assignee={"id": "someone"}),
            "pull request": make_claim(attachments={"nodes": [PULL_REQUEST]}),
        }

        for name, claim in cases.items():
            with self.subTest(name):
                self.sent = []
                returned, moves = self.return_stuck(claim)

                self.assertEqual((returned, moves), ([], []))
                self.assertEqual(self.sent, [{"id": "claim-1"}])

    def test_attachment_with_same_title_is_left_alone_when_bot_did_not_make_it(self) -> None:
        cases = {
            "issue link": make_claim(url="https://github.com/shuck-dev/volley/issues/5"),
            "unknown state": make_claim(prior_state_id="invented"),
            "no metadata": {**make_claim(), "metadata": None},
        }

        for name, attachment in cases.items():
            with self.subTest(name):
                self.assertEqual(self.return_stuck(attachment), ([], []))
                self.assertEqual(self.sent, [])

    def test_bug_that_could_not_be_moved_keeps_claim_and_others_go_back(self) -> None:
        returned, _ = self.return_stuck(
            make_claim(1), make_claim(2), move_error=[RuntimeError("boom"), None]
        )

        self.assertEqual(returned, ["SH-2"])
        self.assertEqual(self.sent, [{"id": "claim-2"}])
        self.assertIn("::error::Could not settle the claim on SH-1. boom", self.output)

    def test_only_claim_of_given_issue_is_cleared(self) -> None:
        self.run_over([make_claim(1), make_claim(2)], lambda: claims.clear_claims("key", "issue-2"))

        self.assertEqual(self.sent, [{"id": "claim-2"}])


if __name__ == "__main__":
    unittest.main()
