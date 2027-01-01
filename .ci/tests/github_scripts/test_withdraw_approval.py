import io
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

REPOSITORY = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPOSITORY / ".github" / "scripts"))
sys.path.insert(0, str(REPOSITORY / ".github" / "scripts" / "clients"))

import bot_review
import call_github
import sync_bot_approved_label as sync

BOT = "volley-reviewer[bot]"
HEAD = "a" * 40

EVENT_TIME = "2026-12-23T12:00:00Z"
BEFORE = "2026-12-23T11:59:59Z"
AFTER = "2026-12-23T12:00:01Z"

ENVIRONMENT = {
    "ACTION": "dequeued",
    "EVENT_TIME": EVENT_TIME,
    "GH_TOKEN": "token",
    "PR": "7",
    "REPO": "owner/repo",
    "BOT_LOGIN": BOT,
}

KEPT_REASONS = (
    "MERGE",
    "MANUAL",
    "MERGE_CONFLICT",
    "CI_TIMEOUT",
    "ALREADY_MERGED",
    "QUEUE_CLEARED",
    "ROLL_BACK",
    "BRANCH_PROTECTIONS",
    "GIT_TREE_INVALID",
    "INVALID_MERGE_COMMIT",
    "UNKNOWN_REMOVAL_REASON",
    "failed_checks",
    "ci_failure",
    "CI_FAILURE ",
    "",
)


def approval(review_id: int, submitted_at: str) -> dict:
    return {
        "id": review_id,
        "node_id": "n",
        "user": {"login": BOT},
        "state": "APPROVED",
        "commit_id": HEAD,
        "submitted_at": submitted_at,
    }


class WithdrawTests(unittest.TestCase):
    def run_main(self, reason: str, dismissal_exit: int = 0, action: str = "dequeued") -> int:
        with (
            patch.dict("os.environ", {**ENVIRONMENT, "ACTION": action, "REASON": reason}),
            patch.object(
                bot_review, "dismiss_own_approvals", return_value=dismissal_exit
            ) as dismiss,
            patch.object(bot_review, "sync_label") as label_sync,
            patch("builtins.print") as printed,
        ):
            exit_code = bot_review.withdraw_approval()

        self.dismiss = dismiss
        self.label_sync = label_sync
        self.log = " ".join(str(call.args[0]) for call in printed.call_args_list)

        return exit_code

    def test_withdrawal_keeps_approval_and_logs_reason_when_reason_is_not_failed_checks(
        self,
    ) -> None:
        for reason in KEPT_REASONS:
            with self.subTest(reason=reason):
                self.assertEqual(self.run_main(reason), 0)
                self.dismiss.assert_not_called()
                self.label_sync.assert_not_called()
                self.assertIn(repr(reason), self.log)

    def test_withdrawal_dismisses_with_failed_checks_message_and_syncs_label_when_checks_fail(
        self,
    ) -> None:
        self.assertEqual(self.run_main("CI_FAILURE"), 0)

        request = self.dismiss.call_args.args[1]
        self.assertEqual(request.body, bot_review.FAILED_CHECKS_MESSAGE)
        self.assertEqual(request.pr, "7")
        self.label_sync.assert_called_once_with("token", "owner/repo", "7", BOT)

    def test_withdrawal_syncs_label_and_fails_job_when_dismissal_fails(self) -> None:
        self.assertEqual(self.run_main("CI_FAILURE", dismissal_exit=1), 1)
        self.label_sync.assert_called_once()

    def test_withdrawal_dismisses_with_draft_message_when_pull_request_returns_to_draft(
        self,
    ) -> None:
        self.assertEqual(self.run_main("", action="converted_to_draft"), 0)

        request = self.dismiss.call_args.args[1]
        self.assertEqual(request.body, bot_review.BACK_TO_DRAFT_MESSAGE)
        self.assertEqual(self.dismiss.call_args.args[2], EVENT_TIME)
        self.label_sync.assert_called_once()

    def test_withdrawal_keeps_approval_when_action_is_neither_dequeued_nor_draft(self) -> None:
        for action in ("ready_for_review", "synchronize", ""):
            with self.subTest(action=action):
                self.assertEqual(self.run_main("CI_FAILURE", action=action), 0)
                self.dismiss.assert_not_called()

    def withdraw_from(self, reviews: list[dict], labels: list[dict]) -> list[int]:
        dismissed = []

        def dismiss(_token, _request, review_id, _message) -> None:
            dismissed.append(review_id)
            next(review for review in reviews if review["id"] == review_id)["state"] = "DISMISSED"

        with (
            patch.dict("os.environ", {**ENVIRONMENT, "ACTION": "converted_to_draft"}),
            patch.object(bot_review, "list_reviews", return_value=reviews),
            patch.object(bot_review, "dismiss_review", side_effect=dismiss),
            patch.object(bot_review, "hide_review"),
            patch.object(sync, "fetch_reviews", return_value=reviews),
            patch.object(
                sync,
                "fetch_pull_request",
                side_effect=lambda *_arguments: {"head": {"sha": HEAD}, "labels": list(labels)},
            ),
            patch.object(sync, "remove_label", side_effect=lambda *_arguments: labels.clear()),
            patch("builtins.print"),
        ):
            self.assertEqual(bot_review.withdraw_approval(), 0)

        return dismissed

    def test_withdrawal_keeps_label_and_newer_approval_when_approval_is_posted_in_draft(
        self,
    ) -> None:
        reviews = [approval(1, BEFORE), approval(2, AFTER)]
        labels = [{"name": sync.LABEL_NAME}]

        self.assertEqual(self.withdraw_from(reviews, labels), [1])
        self.assertEqual(labels, [{"name": sync.LABEL_NAME}])

    def test_withdrawal_dismisses_approval_when_approval_is_stamped_at_event_time(self) -> None:
        self.assertEqual(self.withdraw_from([approval(1, EVENT_TIME)], []), [1])

    def test_withdrawal_succeeds_when_approval_is_already_dismissed(self) -> None:
        reviews = [{**approval(1, BEFORE), "state": "DISMISSED"}]

        self.assertEqual(self.withdraw_from(reviews, []), [])

    def test_withdrawal_fails_run_when_event_time_is_not_utc_timestamp_ending_in_z(self) -> None:
        for event_time in ("", "2026-12-23", "2026-12-23T12:00:00+00:00", "2026-12-23T12:00:00Z "):
            environment = {**ENVIRONMENT, "REASON": "CI_FAILURE", "EVENT_TIME": event_time}

            with (
                self.subTest(event_time=event_time),
                patch.dict("os.environ", environment),
                patch.object(bot_review, "github_api") as api,
                self.assertRaises(SystemExit) as failure,
            ):
                bot_review.withdraw_approval()

            self.assertIn(repr(event_time), str(failure.exception))
            api.assert_not_called()

    def test_withdrawal_logs_each_spared_approval(self) -> None:
        request = bot_review.Request("7", bot_review.DISMISS, "", "owner/repo", BOT)
        reviews = [approval(1, AFTER), approval(2, AFTER)]

        with (
            patch.object(bot_review, "list_reviews", return_value=reviews),
            patch("sys.stdout", new_callable=io.StringIO) as output,
        ):
            self.assertEqual(bot_review.own_approvals("token", request, EVENT_TIME), [])

        self.assertIn("Spared review 1 on PR #7", output.getvalue())
        self.assertIn("Spared review 2 on PR #7", output.getvalue())

    def test_withdraw_flag_needs_no_app_key_or_event(self) -> None:
        with (
            patch.object(sys, "argv", ["bot_review.py", "--withdraw"]),
            patch.dict("os.environ", {**ENVIRONMENT, "REASON": "MERGE"}, clear=True),
            patch.object(bot_review, "mint_installation_token") as mint,
            patch("builtins.print"),
        ):
            self.assertEqual(bot_review.main(), 0)

        mint.assert_not_called()

    def test_dry_run_prints_plan_and_touches_nothing(self) -> None:
        with (
            patch.object(sys, "argv", ["bot_review.py", "--withdraw", "--dry-run"]),
            patch.dict("os.environ", {**ENVIRONMENT, "REASON": "CI_FAILURE"}),
            patch.object(bot_review, "github_api") as api,
            patch.object(bot_review, "sync_label") as label_sync,
            patch("builtins.print") as printed,
        ):
            self.assertEqual(bot_review.main(), 0)

        api.assert_not_called()
        label_sync.assert_not_called()
        self.assertIn("Dry run: would dismiss", printed.call_args.args[0])

    def test_withdrawal_removes_label_in_same_run(self) -> None:
        labels = [{"name": sync.LABEL_NAME}]

        self.assertEqual(self.withdraw_from([approval(1, BEFORE)], labels), [1])
        self.assertEqual(labels, [])


class FailureMessageTests(unittest.TestCase):
    def test_dismissal_tries_second_approval_when_first_fails(self) -> None:
        request = bot_review.Request("7", bot_review.DISMISS, "", "owner/repo", BOT)
        reviews = [approval(1, BEFORE), approval(2, BEFORE)]
        refusal = call_github.GithubError("HTTP 403: not accessible")

        with (
            patch.object(bot_review, "list_reviews", return_value=reviews),
            patch.object(bot_review, "dismiss_review", side_effect=[refusal, None]) as dismiss,
            patch.object(bot_review, "hide_review"),
            patch("sys.stdout", new_callable=io.StringIO),
            patch("sys.stderr", new_callable=io.StringIO),
        ):
            self.assertEqual(bot_review.dismiss_own_approvals("token", request), 1)

        self.assertEqual([call.args[2] for call in dismiss.call_args_list], [1, 2])

    def test_dismissal_leaves_approval_of_person_alone(self) -> None:
        request = bot_review.Request("7", bot_review.DISMISS, "", "owner/repo", BOT)
        persons = [
            {**approval(1, BEFORE), "user": {"login": "someone"}},
            {**approval(2, BEFORE), "user": None},
        ]

        with (
            patch.object(bot_review, "list_reviews", return_value=[*persons, approval(3, BEFORE)]),
            patch.object(bot_review, "dismiss_and_hide", return_value=True) as dismiss,
        ):
            bot_review.dismiss_own_approvals("token", request)

        self.assertEqual([call.args[2]["id"] for call in dismiss.call_args_list], [3])

    def test_review_is_posted_on_current_head_with_its_event(self) -> None:
        request = bot_review.Request("7", "REQUEST_CHANGES", "Needs work.", "owner/repo", BOT)

        with (
            patch.object(
                bot_review, "github_api", side_effect=[{"head": {"sha": HEAD}}, None]
            ) as github_api,
            patch("builtins.print"),
        ):
            bot_review.post_review("token", request)

        sent = github_api.call_args.args
        self.assertIn("repos/owner/repo/pulls/7/reviews", sent)

        for field in (f"commit_id={HEAD}", "event=REQUEST_CHANGES", "body=Needs work."):
            self.assertIn(field, sent)

    def run_dismiss(self, *responses) -> str:
        request = bot_review.Request("7", bot_review.DISMISS, "", "owner/repo", BOT)
        review = {"id": 1, "node_id": "n"}

        with (
            patch.object(bot_review, "github_api", side_effect=responses),
            patch("sys.stdout", new_callable=io.StringIO),
            patch("sys.stderr", new_callable=io.StringIO) as errors,
        ):
            self.assertFalse(bot_review.dismiss_and_hide("token", request, review, "message"))

        return errors.getvalue()

    def test_refused_dismissal_reports_error(self) -> None:
        errors = self.run_dismiss(call_github.GithubError("HTTP 403: not accessible"))

        self.assertIn("Failed to dismiss review 1 on PR #7: HTTP 403: not accessible", errors)

    def test_refused_hide_reports_error(self) -> None:
        errors = self.run_dismiss(None, call_github.GithubError("HTTP 502: bad gateway"))

        self.assertIn("failed to hide it on PR #7: HTTP 502: bad gateway", errors)

    def test_graphql_refusal_reports_errors(self) -> None:
        errors = self.run_dismiss(None, {"errors": [{"message": "viewer cannot minimize"}]})

        self.assertIn("viewer cannot minimize", errors)


class WorkflowTests(unittest.TestCase):
    def test_workflow_puts_only_withdrawal_in_review_group(self) -> None:
        workflow = REPOSITORY / ".github" / "workflows" / "bot-withdraw-approval.yml"
        expected = (
            "(github.event.action == 'converted_to_draft' "
            f"|| github.event.reason == '{bot_review.FAILED_CHECKS_REASON}') "
            "&& 'bot-review' || 'bot-withdraw-kept'"
        )

        self.assertIn(expected, workflow.read_text())


if __name__ == "__main__":
    unittest.main()
