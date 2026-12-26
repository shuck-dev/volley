import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".github" / "scripts"))

import sync_bot_approved_label as sync

BOT = "volley-reviewer[bot]"
HEAD = "a" * 40
OLD_HEAD = "b" * 40


def review(state: str, commit_id: str = HEAD, login: str = BOT) -> dict:
    return {"user": {"login": login} if login else None, "state": state, "commit_id": commit_id}


class ApprovalStandsTests(unittest.TestCase):
    def test_approval_on_current_head_stands(self) -> None:
        self.assertTrue(sync.approval_stands([review("APPROVED")], BOT, HEAD))

    def test_approval_on_old_head_does_not_stand(self) -> None:
        self.assertFalse(sync.approval_stands([review("APPROVED", commit_id=OLD_HEAD)], BOT, HEAD))

    def test_dismissed_review_removes_approval(self) -> None:
        reviews = [review("APPROVED"), review("DISMISSED")]

        self.assertFalse(sync.approval_stands(reviews, BOT, HEAD))

    def test_approval_stands_when_comment_follows(self) -> None:
        reviews = [review("APPROVED"), review("COMMENTED")]

        self.assertTrue(sync.approval_stands(reviews, BOT, HEAD))

    def test_approval_on_current_head_stands_when_dismissal_precedes(self) -> None:
        reviews = [review("APPROVED", commit_id=OLD_HEAD), review("DISMISSED"), review("APPROVED")]

        self.assertTrue(sync.approval_stands(reviews, BOT, HEAD))

    def test_approval_from_another_user_or_deleted_account_does_not_count(self) -> None:
        reviews = [review("APPROVED", login="someone"), review("APPROVED", login=None)]

        self.assertFalse(sync.approval_stands(reviews, BOT, HEAD))

    def test_request_changes_replaces_earlier_approval(self) -> None:
        reviews = [review("APPROVED"), review("CHANGES_REQUESTED")]

        self.assertFalse(sync.approval_stands(reviews, BOT, HEAD))


class PlanLabelChangeTests(unittest.TestCase):
    def test_label_change_plan_matches_label_and_approval_state(self) -> None:
        self.assertEqual(sync.plan_label_change(False, True), sync.ADD)
        self.assertEqual(sync.plan_label_change(True, False), sync.REMOVE)
        self.assertEqual(sync.plan_label_change(True, True), sync.KEEP)
        self.assertEqual(sync.plan_label_change(False, False), sync.KEEP)


class SyncOnceTests(unittest.TestCase):
    def run_sync(self, has_label: bool, reviews: list[dict]) -> str:
        pull_request = {
            "head": {"sha": HEAD},
            "labels": [{"name": sync.LABEL_NAME}] if has_label else [],
        }

        with patch.object(sync, "fetch_pull_request", return_value=pull_request), patch.object(
            sync, "fetch_reviews", return_value=reviews
        ), patch.object(sync, "add_label") as add, patch.object(sync, "remove_label") as remove:
            change = sync.sync_once("token", "owner/repo", "7", BOT)

        if change == sync.ADD:
            add.assert_called_once_with("token", "owner/repo", "7")
            remove.assert_not_called()
        elif change == sync.REMOVE:
            remove.assert_called_once_with("token", "owner/repo", "7")
            add.assert_not_called()
        else:
            add.assert_not_called()
            remove.assert_not_called()

        return change

    def test_sync_keeps_label_when_approval_stands(self) -> None:
        self.assertEqual(self.run_sync(True, [review("APPROVED")]), sync.KEEP)

    def test_sync_adds_missing_label_when_approval_stands(self) -> None:
        self.assertEqual(self.run_sync(False, [review("APPROVED")]), sync.ADD)

    def test_sync_removes_label_when_approval_is_dismissed(self) -> None:
        self.assertEqual(self.run_sync(True, [review("DISMISSED")]), sync.REMOVE)

    def test_sync_changes_nothing_when_there_is_no_label_or_approval(self) -> None:
        self.assertEqual(self.run_sync(False, [review("DISMISSED")]), sync.KEEP)


class RemoveLabelTests(unittest.TestCase):
    def remove(self, labels: list[dict]) -> None:
        refusal = sync.GithubError("HTTP 404: Label does not exist")

        with patch.object(sync, "github_api", side_effect=refusal), patch.object(
            sync, "fetch_pull_request", return_value={"labels": labels}
        ):
            sync.remove_label("token", "owner/repo", "7")

    def test_label_removal_succeeds_when_another_run_already_removed_label(self) -> None:
        self.remove([])

    def test_label_removal_raises_when_label_is_still_on(self) -> None:
        with self.assertRaises(sync.GithubError):
            self.remove([{"name": sync.LABEL_NAME}])


class SyncLabelTests(unittest.TestCase):
    def test_sync_stops_when_pass_finds_nothing_to_change(self) -> None:
        with patch.object(sync, "sync_once", side_effect=[sync.ADD, sync.KEEP]) as once:
            result = sync.sync_label("token", "owner/repo", "7", BOT)

        self.assertEqual(result, sync.KEEP)
        self.assertEqual(once.call_count, 2)

    def test_sync_reports_last_change_when_passes_run_out(self) -> None:
        with patch.object(sync, "sync_once", side_effect=[sync.ADD, sync.REMOVE, sync.ADD]) as once:
            result = sync.sync_label("token", "owner/repo", "7", BOT)

        self.assertEqual(result, sync.ADD)
        self.assertEqual(once.call_count, sync.MAX_PASSES)


if __name__ == "__main__":
    unittest.main()
