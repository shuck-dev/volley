import io
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

REPOSITORY = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPOSITORY / ".github" / "scripts"))

import bot_review
import sync_bot_approved_label as sync

BOT = "volley-reviewer[bot]"
HEAD = "a" * 40

ENVIRONMENT = {"GH_TOKEN": "token", "PR": "7", "REPO": "owner/repo", "BOT_LOGIN": BOT}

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


class DequeueTests(unittest.TestCase):
    def run_main(self, reason: str, dismissal_exit: int = 0) -> int:
        with (
            patch.dict("os.environ", {**ENVIRONMENT, "REASON": reason}),
            patch.object(bot_review, "dismiss_own_approvals", return_value=dismissal_exit) as dismiss,
            patch.object(bot_review, "sync_label") as label_sync,
            patch("builtins.print") as printed,
        ):
            exit_code = bot_review.dismiss_after_dequeue()

        self.dismiss = dismiss
        self.label_sync = label_sync
        self.log = " ".join(str(call.args[0]) for call in printed.call_args_list)

        return exit_code

    def test_every_other_reason_leaves_the_approval_and_is_logged(self) -> None:
        for reason in KEPT_REASONS:
            with self.subTest(reason=reason):
                self.assertEqual(self.run_main(reason), 0)
                self.dismiss.assert_not_called()
                self.label_sync.assert_not_called()
                self.assertIn(repr(reason), self.log)

    def test_failed_checks_dismisses_with_the_message_then_syncs_the_label(self) -> None:
        self.assertEqual(self.run_main("CI_FAILURE"), 0)

        request = self.dismiss.call_args.args[1]
        self.assertEqual(request.body, bot_review.FAILED_CHECKS_MESSAGE)
        self.assertEqual(request.pr, "7")
        self.label_sync.assert_called_once_with("token", "owner/repo", "7", BOT)

    def test_failed_dismissal_still_syncs_the_label_and_fails_the_job(self) -> None:
        self.assertEqual(self.run_main("CI_FAILURE", dismissal_exit=1), 1)
        self.label_sync.assert_called_once()

    def test_dequeued_flag_needs_no_app_key_or_event(self) -> None:
        with (
            patch.object(sys, "argv", ["bot_review.py", "--dequeued"]),
            patch.dict("os.environ", {**ENVIRONMENT, "REASON": "MERGE"}, clear=True),
            patch.object(bot_review, "mint_installation_token") as mint,
            patch("builtins.print"),
        ):
            self.assertEqual(bot_review.main(), 0)

        mint.assert_not_called()

    def test_dry_run_prints_the_plan_and_touches_nothing(self) -> None:
        with (
            patch.object(sys, "argv", ["bot_review.py", "--dequeued", "--dry-run"]),
            patch.dict("os.environ", {**ENVIRONMENT, "REASON": "CI_FAILURE"}),
            patch.object(bot_review, "github_api") as api,
            patch.object(bot_review, "sync_label") as label_sync,
            patch("builtins.print") as printed,
        ):
            self.assertEqual(bot_review.main(), 0)

        api.assert_not_called()
        label_sync.assert_not_called()
        self.assertIn("Dry run: would dismiss", printed.call_args.args[0])

    def test_label_comes_off_in_the_same_run(self) -> None:
        reviews = [
            {"id": 1, "node_id": "n", "user": {"login": BOT}, "state": "APPROVED", "commit_id": HEAD}
        ]
        labels = [{"name": sync.LABEL_NAME}]

        def dismiss(*_arguments) -> None:
            reviews[0]["state"] = "DISMISSED"

        with (
            patch.dict("os.environ", {**ENVIRONMENT, "REASON": "CI_FAILURE"}),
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
            self.assertEqual(bot_review.dismiss_after_dequeue(), 0)

        self.assertEqual(labels, [])


class FailureMessageTests(unittest.TestCase):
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

    def test_refused_dismissal_reports_the_error(self) -> None:
        errors = self.run_dismiss(sync.GithubError("HTTP 403: not accessible"))

        self.assertIn("Failed to dismiss review 1 on PR #7: HTTP 403: not accessible", errors)

    def test_refused_hide_reports_the_error(self) -> None:
        errors = self.run_dismiss(None, sync.GithubError("HTTP 502: bad gateway"))

        self.assertIn("failed to hide it on PR #7: HTTP 502: bad gateway", errors)

    def test_graphql_refusal_reports_its_errors(self) -> None:
        errors = self.run_dismiss(None, {"errors": [{"message": "viewer cannot minimize"}]})

        self.assertIn("viewer cannot minimize", errors)


class WorkflowTests(unittest.TestCase):
    def test_only_the_failing_reason_shares_the_review_group(self) -> None:
        workflow = REPOSITORY / ".github" / "workflows" / "bot-dismiss-on-dequeue.yml"
        expected = (
            f"github.event.reason == '{bot_review.FAILED_CHECKS_REASON}' "
            "&& 'bot-review' || 'bot-dequeue-kept'"
        )

        self.assertIn(expected, workflow.read_text())


if __name__ == "__main__":
    unittest.main()
